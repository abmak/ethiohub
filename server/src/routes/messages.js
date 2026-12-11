import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
import { asyncHandler } from '../utils/helpers.js';

const router = Router();

router.get('/conversations', requireAuth, asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT c.*, mr.last_read_at,
       (SELECT count(*) FROM messages msg WHERE msg.conversation_id = c.id
         AND msg.created_at > COALESCE(mr.last_read_at, '-infinity')
         AND msg.sender_id <> $1)::int AS unread,
       (SELECT row_to_json(x) FROM (
          SELECT msg.body, msg.created_at, msg.sender_id
          FROM messages msg WHERE msg.conversation_id = c.id
          ORDER BY msg.created_at DESC LIMIT 1) x) AS last_message,
       (SELECT json_agg(json_build_object('id', u.id, 'username', u.username,
          'fullName', u.full_name, 'avatarUrl', u.avatar_url))
        FROM conversation_members cm JOIN users u ON u.id = cm.user_id
        WHERE cm.conversation_id = c.id) AS members
     FROM conversations c
     JOIN conversation_members cm ON cm.conversation_id = c.id AND cm.user_id = $1
     LEFT JOIN message_reads mr ON mr.conversation_id = c.id AND mr.user_id = $1
     ORDER BY COALESCE((SELECT max(created_at) FROM messages WHERE conversation_id = c.id), c.created_at) DESC`,
    [req.user.id]
  );
  res.json({ conversations: rows });
}));

router.post('/conversations', requireAuth, asyncHandler(async (req, res) => {
  const { participantIds = [], title = null, type = 'direct', eventId = null } = req.body || {};
  const others = [...new Set(participantIds.filter((id) => id !== req.user.id))];
  if (!others.length) return res.status(400).json({ error: 'Select at least one participant' });

  if (type === 'direct' && others.length === 1) {
    const existing = await one(
      `SELECT c.id FROM conversations c
       WHERE c.type = 'direct'
         AND (SELECT count(*) FROM conversation_members WHERE conversation_id = c.id) = 2
         AND EXISTS(SELECT 1 FROM conversation_members WHERE conversation_id = c.id AND user_id = $1)
         AND EXISTS(SELECT 1 FROM conversation_members WHERE conversation_id = c.id AND user_id = $2)`,
      [req.user.id, others[0]]
    );
    if (existing) return res.json({ conversationId: existing.id });
  }

  const convo = await one(
    `INSERT INTO conversations (type, title, event_id, created_by) VALUES ($1, $2, $3, $4) RETURNING *`,
    [type, title || null, eventId, req.user.id]
  );
  const members = [req.user.id, ...others];
  for (const memberId of members) {
    await query(
      `INSERT INTO conversation_members (conversation_id, user_id) VALUES ($1, $2) ON CONFLICT DO NOTHING`,
      [convo.id, memberId]
    );
  }
  res.status(201).json({ conversationId: convo.id });
}));

router.get('/conversations/:id/messages', requireAuth, asyncHandler(async (req, res) => {
  const member = await one(
    'SELECT 1 FROM conversation_members WHERE conversation_id = $1 AND user_id = $2',
    [req.params.id, req.user.id]
  );
  if (!member) return res.status(403).json({ error: 'Not a member of this conversation' });

  const rows = await many(
    `SELECT m.*, u.username, u.full_name, u.avatar_url,
       (SELECT row_to_json(r) FROM (SELECT body, sender_id FROM messages WHERE id = m.reply_to_id) r) AS reply_to
     FROM messages m JOIN users u ON u.id = m.sender_id
     WHERE m.conversation_id = $1 ORDER BY m.created_at ASC LIMIT 200`,
    [req.params.id]
  );
  await query(
    `INSERT INTO message_reads (conversation_id, user_id, last_read_at) VALUES ($1, $2, now())
     ON CONFLICT (conversation_id, user_id) DO UPDATE SET last_read_at = now()`,
    [req.params.id, req.user.id]
  );
  res.json({ messages: rows });
}));

router.post('/conversations/:id/messages', requireAuth, asyncHandler(async (req, res) => {
  const member = await one(
    'SELECT 1 FROM conversation_members WHERE conversation_id = $1 AND user_id = $2',
    [req.params.id, req.user.id]
  );
  if (!member) return res.status(403).json({ error: 'Not a member of this conversation' });

  const body = String(req.body?.body || '').trim();
  const media = Array.isArray(req.body?.media) ? req.body.media : [];
  if (!body && !media.length) return res.status(400).json({ error: 'Message is empty' });

  const row = await one(
    `INSERT INTO messages (conversation_id, sender_id, body, media, reply_to_id)
     VALUES ($1, $2, $3, $4, $5) RETURNING *`,
    [req.params.id, req.user.id, body, JSON.stringify(media), req.body?.replyToId || null]
  );
  req.app.get('io')?.to(`conversation:${req.params.id}`).emit('message:new', row);

  await query(
    `INSERT INTO message_reads (conversation_id, user_id, last_read_at) VALUES ($1, $2, now())
     ON CONFLICT (conversation_id, user_id) DO UPDATE SET last_read_at = now()`,
    [req.params.id, req.user.id]
  );
  res.status(201).json({ message: row });
}));

router.post('/conversations/:id/read', requireAuth, asyncHandler(async (req, res) => {
  await query(
    `INSERT INTO message_reads (conversation_id, user_id, last_read_at) VALUES ($1, $2, now())
     ON CONFLICT (conversation_id, user_id) DO UPDATE SET last_read_at = now()`,
    [req.params.id, req.user.id]
  );
  res.json({ ok: true });
}));

router.post('/conversations/:id/members', requireAuth, asyncHandler(async (req, res) => {
  const { userIds = [] } = req.body || {};
  for (const userId of userIds) {
    await query(
      `INSERT INTO conversation_members (conversation_id, user_id) VALUES ($1, $2) ON CONFLICT DO NOTHING`,
      [req.params.id, userId]
    );
  }
  res.json({ ok: true });
}));

export default router;
