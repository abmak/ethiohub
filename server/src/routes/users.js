import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth, optionalAuth, publicUser } from '../middleware/auth.js';
import { asyncHandler, notify, awardPoints, pagination } from '../utils/helpers.js';

const router = Router();

const PROFILE_COLUMNS = (alias = 'u') => `
  ${alias}.*,
  (SELECT count(*) FROM follows WHERE following_id = ${alias}.id)::int AS followers,
  (SELECT count(*) FROM follows WHERE follower_id = ${alias}.id)::int AS following,
  (SELECT count(*) FROM posts WHERE author_id = ${alias}.id)::int AS post_count`;

router.get('/search', optionalAuth, asyncHandler(async (req, res) => {
  const q = String(req.query.q || '').trim();
  if (!q) return res.json({ users: [] });
  const users = await many(
    `SELECT ${PROFILE_COLUMNS()} FROM users u
     WHERE u.status = 'active'
       AND (u.username ILIKE $1 OR u.full_name ILIKE $1 OR u.profession ILIKE $1 OR $2 = ANY(u.interests))
     ORDER BY u.is_verified DESC, u.points DESC LIMIT 20`,
    [`%${q}%`, q.toLowerCase()]
  );
  res.json({ users: users.map(publicUser) });
}));

router.get('/discover', requireAuth, asyncHandler(async (req, res) => {
  const { limit } = pagination(req);
  const users = await many(
    `SELECT ${PROFILE_COLUMNS()},
       (SELECT count(*) FROM follows f
          WHERE f.follower_id = $1 AND f.following_id = u.id)::int AS is_following,
       (SELECT count(*) FROM follows f1
         JOIN follows f2 ON f1.following_id = f2.following_id
        WHERE f1.follower_id = $1 AND f2.follower_id = u.id)::int AS mutual
     FROM users u
     WHERE u.id <> $1 AND u.status = 'active'
       AND NOT EXISTS (SELECT 1 FROM follows f WHERE f.follower_id = $1 AND f.following_id = u.id)
     ORDER BY
       (SELECT count(*) FROM follows f1 JOIN follows f2 ON f1.following_id = f2.following_id
         WHERE f1.follower_id = $1 AND f2.follower_id = u.id) DESC,
       (u.interests && (SELECT interests FROM users WHERE id = $1)) DESC,
       u.points DESC
     LIMIT $2`,
    [req.user.id, limit]
  );
  res.json({ users: users.map((u) => ({ ...publicUser(u), mutual: u.mutual, isFollowing: false })) });
}));

router.get('/suggestions/events', requireAuth, asyncHandler(async (req, res) => {
  const users = await many(
    `SELECT DISTINCT ${PROFILE_COLUMNS()}, e.title AS event_title, e.id AS event_id
     FROM event_registrations er
     JOIN events e ON e.id = er.event_id
     JOIN users u ON u.id = er.user_id
     WHERE er.event_id IN (SELECT event_id FROM event_registrations WHERE user_id = $1)
       AND er.user_id <> $1
     LIMIT 20`,
    [req.user.id]
  );
  res.json({ users: users.map((u) => ({ ...publicUser(u), sharedEvent: u.event_title, eventId: u.event_id })) });
}));

router.get('/connections/pending', requireAuth, asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT cr.id, cr.status, cr.created_at, ${PROFILE_COLUMNS('u')}
     FROM connection_requests cr JOIN users u ON u.id = cr.sender_id
     WHERE cr.receiver_id = $1 AND cr.status = 'pending'
     ORDER BY cr.created_at DESC`,
    [req.user.id]
  );
  res.json({ requests: rows.map((r) => ({ id: r.id, status: r.status, createdAt: r.created_at, user: publicUser(r) })) });
}));

router.post('/connections/:userId', requireAuth, asyncHandler(async (req, res) => {
  if (req.params.userId === req.user.id) return res.status(400).json({ error: 'Cannot connect to yourself' });
  const target = await one('SELECT id, full_name FROM users WHERE id = $1', [req.params.userId]);
  if (!target) return res.status(404).json({ error: 'User not found' });

  const request = await one(
    `INSERT INTO connection_requests (sender_id, receiver_id) VALUES ($1, $2)
     ON CONFLICT (sender_id, receiver_id) DO UPDATE SET status = 'pending'
     RETURNING *`,
    [req.user.id, target.id]
  );
  await notify(target.id, req.user.id, 'connection_request', `${req.user.full_name} sent you a connection request`, 'user', req.user.id);
  res.status(201).json({ request });
}));

router.post('/connections/:id/:action', requireAuth, asyncHandler(async (req, res) => {
  const action = req.params.action;
  if (!['accept', 'reject'].includes(action)) return res.status(400).json({ error: 'Invalid action' });
  const request = await one(
    `UPDATE connection_requests SET status = $3
     WHERE id = $1 AND receiver_id = $2 AND status = 'pending' RETURNING *`,
    [req.params.id, req.user.id, action === 'accept' ? 'accepted' : 'rejected']
  );
  if (!request) return res.status(404).json({ error: 'Request not found' });
  if (action === 'accept') {
    await notify(request.sender_id, req.user.id, 'connection_accepted', `${req.user.full_name} accepted your connection request`, 'user', req.user.id);
    await awardPoints(req.user.id, 3, 'connection.accepted');
  }
  res.json({ request });
}));

router.get('/:username', optionalAuth, asyncHandler(async (req, res) => {
  const user = await one(
    `SELECT ${PROFILE_COLUMNS()},
       (SELECT count(*) FROM follows WHERE follower_id = $2 AND following_id = u.id)::int AS is_following,
       (SELECT count(*) FROM connection_requests
         WHERE sender_id = $2 AND receiver_id = u.id AND status = 'pending')::int AS connection_pending
     FROM users u WHERE lower(u.username) = lower($1)`,
    [req.params.username, req.user?.id || null]
  );
  if (!user) return res.status(404).json({ error: 'User not found' });
  if (!user.profile_public && user.id !== req.user?.id) {
    return res.json({ user: { id: user.id, username: user.username, fullName: user.full_name, avatarUrl: user.avatar_url, isPrivate: true } });
  }

  const [posts, events, communities, badges] = await Promise.all([
    many(
      `SELECT p.*, (SELECT count(*) FROM post_likes WHERE post_id = p.id)::int AS like_count,
              (SELECT count(*) FROM comments WHERE post_id = p.id)::int AS comment_count
       FROM posts p WHERE p.author_id = $1 ORDER BY p.created_at DESC LIMIT 24`,
      [user.id]
    ),
    many(
      `SELECT e.*, (SELECT count(*) FROM event_registrations WHERE event_id = e.id AND status = 'attending')::int AS attendee_count
       FROM events e JOIN event_registrations er ON er.event_id = e.id
       WHERE er.user_id = $1 AND er.status IN ('attending','interested') ORDER BY e.starts_at DESC LIMIT 12`,
      [user.id]
    ),
    many(
      `SELECT c.*, (SELECT count(*) FROM community_members WHERE community_id = c.id)::int AS member_count
       FROM communities c JOIN community_members cm ON cm.community_id = c.id
       WHERE cm.user_id = $1 LIMIT 12`,
      [user.id]
    ),
    many(
      `SELECT b.code, b.name, b.description, ub.earned_at FROM user_badges ub
       JOIN badges b ON b.id = ub.badge_id WHERE ub.user_id = $1 ORDER BY ub.earned_at DESC`,
      [user.id]
    ),
  ]);

  res.json({
    user: {
      ...publicUser(user),
      followers: user.followers,
      following: user.following,
      postCount: user.post_count,
      isFollowing: user.is_following > 0,
      connectionPending: user.connection_pending > 0,
      badges,
    },
    posts,
    events,
    communities,
  });
}));

router.post('/:id/follow', requireAuth, asyncHandler(async (req, res) => {
  if (req.params.id === req.user.id) return res.status(400).json({ error: 'Cannot follow yourself' });
  const target = await one('SELECT id, full_name FROM users WHERE id = $1', [req.params.id]);
  if (!target) return res.status(404).json({ error: 'User not found' });

  const existing = await one('SELECT 1 FROM follows WHERE follower_id = $1 AND following_id = $2', [req.user.id, target.id]);
  if (existing) {
    await query('DELETE FROM follows WHERE follower_id = $1 AND following_id = $2', [req.user.id, target.id]);
    return res.json({ following: false });
  }
  await query('INSERT INTO follows (follower_id, following_id) VALUES ($1, $2)', [req.user.id, target.id]);
  await notify(target.id, req.user.id, 'follow', `${req.user.full_name} started following you`, 'user', req.user.id);
  res.json({ following: true });
}));

router.post('/:id/block', requireAuth, asyncHandler(async (req, res) => {
  await query('DELETE FROM follows WHERE (follower_id = $1 AND following_id = $2) OR (follower_id = $2 AND following_id = $1)', [req.user.id, req.params.id]);
  await query(
    `INSERT INTO reports (reporter_id, target_type, target_id, reason, details, status)
     VALUES ($1, 'user', $2, 'blocked', 'User blocked by account holder', 'resolved')`,
    [req.user.id, req.params.id]
  );
  res.json({ blocked: true });
}));

router.get('/:id/followers', asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT ${PROFILE_COLUMNS()} FROM follows f JOIN users u ON u.id = f.follower_id
     WHERE f.following_id = $1 LIMIT 100`,
    [req.params.id]
  );
  res.json({ users: rows.map(publicUser) });
}));

router.get('/:id/following', asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT ${PROFILE_COLUMNS()} FROM follows f JOIN users u ON u.id = f.following_id
     WHERE f.follower_id = $1 LIMIT 100`,
    [req.params.id]
  );
  res.json({ users: rows.map(publicUser) });
}));

export default router;
