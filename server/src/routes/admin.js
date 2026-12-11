import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth, requireRole } from '../middleware/auth.js';
import { asyncHandler, pagination } from '../utils/helpers.js';

const router = Router();
router.use(requireAuth, requireRole('admin', 'moderator'));

router.get('/stats', asyncHandler(async (_req, res) => {
  const totals = await one(
    `SELECT
      (SELECT count(*) FROM users)::int AS users,
      (SELECT count(*) FROM users WHERE created_at > now() - interval '7 days')::int AS new_users,
      (SELECT count(*) FROM posts)::int AS posts,
      (SELECT count(*) FROM events)::int AS events,
      (SELECT count(*) FROM events WHERE kind = 'meetup')::int AS meetups,
      (SELECT count(*) FROM event_registrations WHERE status = 'attending')::int AS registrations,
      (SELECT count(*) FROM communities)::int AS communities,
      (SELECT count(*) FROM messages)::int AS messages,
      (SELECT count(*) FROM reports WHERE status = 'open')::int AS open_reports,
      (SELECT count(*) FROM users WHERE is_verified)::int AS verified_users,
      (SELECT count(*) FROM users WHERE account_type = 'business')::int AS business_accounts,
      (SELECT COALESCE(sum(price), 0) FROM events e
         JOIN event_registrations r ON r.event_id = e.id
        WHERE e.is_paid AND r.status = 'attending')::numeric AS event_revenue`
  );
  const growth = await many(
    `SELECT to_char(day, 'YYYY-MM-DD') AS day,
       (SELECT count(*) FROM users WHERE created_at::date = day)::int AS users,
       (SELECT count(*) FROM posts WHERE created_at::date = day)::int AS posts,
       (SELECT count(*) FROM event_registrations WHERE created_at::date = day)::int AS registrations
     FROM generate_series(current_date - interval '13 days', current_date, interval '1 day') AS day`
  );
  const categories = await many(
    `SELECT category, count(*)::int AS count FROM events GROUP BY category ORDER BY count DESC LIMIT 10`
  );
  res.json({ totals, growth, categories });
}));

router.get('/users', asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req, 25);
  const params = [];
  let where = 'WHERE 1=1';
  if (req.query.q) { params.push(`%${req.query.q}%`); where += ` AND (username ILIKE $${params.length} OR full_name ILIKE $${params.length})`; }
  if (req.query.status) { params.push(req.query.status); where += ` AND status = $${params.length}`; }
  if (req.query.accountType) { params.push(req.query.accountType); where += ` AND account_type = $${params.length}`; }
  params.push(limit, offset);
  const rows = await many(
    `SELECT u.*, (SELECT count(*) FROM posts WHERE author_id = u.id)::int AS post_count,
       (SELECT count(*) FROM follows WHERE following_id = u.id)::int AS follower_count
     FROM users u ${where} ORDER BY u.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  res.json({ users: rows });
}));

router.patch('/users/:id', asyncHandler(async (req, res) => {
  const { status, platformRole, isVerified, accountType } = req.body || {};
  const current = await one('SELECT * FROM users WHERE id = $1', [req.params.id]);
  if (!current) return res.status(404).json({ error: 'User not found' });
  const updated = await one(
    `UPDATE users SET status = COALESCE($2, status), platform_role = COALESCE($3, platform_role),
       is_verified = COALESCE($4, is_verified), account_type = COALESCE($5, account_type)
     WHERE id = $1 RETURNING *`,
    [req.params.id, status || null, platformRole || null, isVerified ?? null, accountType || null]
  );
  await query(
    `INSERT INTO audit_logs (actor_id, action, entity_type, entity_id, meta) VALUES ($1, 'user.updated', 'user', $2, $3)`,
    [req.user.id, req.params.id, JSON.stringify(req.body)]
  );
  res.json({ user: updated });
}));

router.get('/events', asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req, 25);
  const params = [];
  let where = 'WHERE 1=1';
  if (req.query.status) { params.push(req.query.status); where += ` AND e.status = $${params.length}`; }
  if (req.query.q) { params.push(`%${req.query.q}%`); where += ` AND e.title ILIKE $${params.length}`; }
  params.push(limit, offset);
  const rows = await many(
    `SELECT e.*, u.username AS organizer_username, u.full_name AS organizer_name,
       (SELECT count(*) FROM event_registrations r WHERE r.event_id = e.id AND r.status = 'attending')::int AS attendee_count,
       (SELECT count(*) FROM reports rp WHERE rp.target_type = 'event' AND rp.target_id = e.id AND rp.status = 'open')::int AS report_count
     FROM events e JOIN users u ON u.id = e.organizer_id
     ${where} ORDER BY e.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  res.json({ events: rows });
}));

router.patch('/events/:id', asyncHandler(async (req, res) => {
  const { status, isFeatured } = req.body || {};
  const updated = await one(
    `UPDATE events SET status = COALESCE($2, status), is_featured = COALESCE($3, is_featured)
     WHERE id = $1 RETURNING *`,
    [req.params.id, status || null, isFeatured ?? null]
  );
  if (!updated) return res.status(404).json({ error: 'Event not found' });
  await query(
    `INSERT INTO audit_logs (actor_id, action, entity_type, entity_id, meta) VALUES ($1, 'event.moderated', 'event', $2, $3)`,
    [req.user.id, req.params.id, JSON.stringify(req.body)]
  );
  res.json({ event: updated });
}));

router.get('/reports', asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req, 25);
  const params = [];
  let where = 'WHERE 1=1';
  if (req.query.status) { params.push(req.query.status); where += ` AND r.status = $${params.length}`; }
  params.push(limit, offset);
  const rows = await many(
    `SELECT r.*, u.username AS reporter_username, u.full_name AS reporter_name,
       CASE
         WHEN r.target_type = 'post' THEN (SELECT left(body, 160) FROM posts WHERE id = r.target_id)
         WHEN r.target_type = 'event' THEN (SELECT title FROM events WHERE id = r.target_id)
         WHEN r.target_type = 'user' THEN (SELECT full_name FROM users WHERE id = r.target_id)
         ELSE NULL END AS target_label
     FROM reports r JOIN users u ON u.id = r.reporter_id
     ${where} ORDER BY r.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  res.json({ reports: rows });
}));

router.patch('/reports/:id', asyncHandler(async (req, res) => {
  const status = String(req.body?.status || '');
  if (!['open', 'reviewing', 'resolved', 'dismissed'].includes(status)) {
    return res.status(400).json({ error: 'Invalid status' });
  }
  const report = await one('UPDATE reports SET status = $2 WHERE id = $1 RETURNING *', [req.params.id, status]);
  if (!report) return res.status(404).json({ error: 'Report not found' });
  if (status === 'resolved' && req.body?.removeContent) {
    if (report.target_type === 'post') await query('DELETE FROM posts WHERE id = $1', [report.target_id]);
    if (report.target_type === 'event') await query(`UPDATE events SET status = 'cancelled' WHERE id = $1`, [report.target_id]);
  }
  await query(
    `INSERT INTO audit_logs (actor_id, action, entity_type, entity_id, meta) VALUES ($1, 'report.reviewed', 'report', $2, $3)`,
    [req.user.id, report.id, JSON.stringify({ status })]
  );
  res.json({ report });
}));

router.get('/communities', asyncHandler(async (_req, res) => {
  const rows = await many(
    `SELECT c.*, u.username AS owner_username,
       (SELECT count(*) FROM community_members m WHERE m.community_id = c.id)::int AS member_count
     FROM communities c JOIN users u ON u.id = c.owner_id ORDER BY c.created_at DESC LIMIT 100`
  );
  res.json({ communities: rows });
}));

router.get('/audit', requireRole('admin'), asyncHandler(async (req, res) => {
  const { limit } = pagination(req, 50);
  const rows = await many(
    `SELECT a.*, u.username AS actor_username FROM audit_logs a
     LEFT JOIN users u ON u.id = a.actor_id ORDER BY a.created_at DESC LIMIT $1`,
    [limit]
  );
  res.json({ logs: rows });
}));

router.post('/users/:id/verify', asyncHandler(async (req, res) => {
  const user = await one(
    `UPDATE users SET is_verified = $2 WHERE id = $1 RETURNING id, username, is_verified`,
    [req.params.id, req.body?.verified !== false]
  );
  if (!user) return res.status(404).json({ error: 'User not found' });
  await query(
    `INSERT INTO notifications (user_id, type, body) VALUES ($1, 'verification', $2)`,
    [user.id, user.is_verified ? 'Your account is now verified' : 'Your verification was removed']
  );
  res.json({ user });
}));

export default router;
