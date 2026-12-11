import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
import { asyncHandler, pagination } from '../utils/helpers.js';

const router = Router();

router.get('/', requireAuth, asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req, 40);
  const params = [req.user.id];
  let where = 'WHERE n.user_id = $1';
  if (req.query.unread === 'true') where += ' AND n.is_read = false';
  if (req.query.type) { params.push(req.query.type); where += ` AND n.type = $${params.length}`; }
  params.push(limit, offset);

  const rows = await many(
    `SELECT n.*, u.username AS actor_username, u.full_name AS actor_name, u.avatar_url AS actor_avatar
     FROM notifications n LEFT JOIN users u ON u.id = n.actor_id
     ${where} ORDER BY n.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  const unread = await one('SELECT count(*)::int AS c FROM notifications WHERE user_id = $1 AND is_read = false', [req.user.id]);
  res.json({ notifications: rows, unreadCount: unread.c });
}));

router.post('/read-all', requireAuth, asyncHandler(async (req, res) => {
  await query('UPDATE notifications SET is_read = true WHERE user_id = $1', [req.user.id]);
  res.json({ ok: true });
}));

router.post('/:id/read', requireAuth, asyncHandler(async (req, res) => {
  await query('UPDATE notifications SET is_read = true WHERE id = $1 AND user_id = $2', [req.params.id, req.user.id]);
  res.json({ ok: true });
}));

router.get('/preferences', requireAuth, asyncHandler(async (req, res) => {
  res.json({
    preferences: {
      social: true,
      connections: true,
      events: true,
      messages: true,
      communities: true,
      marketing: false,
    },
  });
}));

export default router;
