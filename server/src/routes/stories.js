import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
import { asyncHandler } from '../utils/helpers.js';

const router = Router();

const mapStory = (s) => ({
  id: s.id,
  mediaUrl: s.media_url,
  mediaType: s.media_type,
  caption: s.caption,
  expiresAt: s.expires_at,
  createdAt: s.created_at,
});

router.get('/', requireAuth, asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT s.*, u.username, u.full_name, u.avatar_url,
       EXISTS(SELECT 1 FROM story_views sv WHERE sv.story_id = s.id AND sv.viewer_id = $1) AS seen
     FROM stories s JOIN users u ON u.id = s.author_id
     WHERE s.expires_at > now()
       AND (s.author_id = $1 OR s.author_id IN (SELECT following_id FROM follows WHERE follower_id = $1))
     ORDER BY s.created_at ASC`,
    [req.user.id]
  );

  const grouped = new Map();
  for (const row of rows) {
    if (!grouped.has(row.author_id)) {
      grouped.set(row.author_id, {
        userId: row.author_id,
        username: row.username,
        fullName: row.full_name,
        avatarUrl: row.avatar_url,
        seen: true,
        stories: [],
      });
    }
    const group = grouped.get(row.author_id);
    group.seen = group.seen && row.seen;
    group.stories.push(mapStory(row));
  }
  res.json({ stories: [...grouped.values()] });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const { mediaUrl, mediaType = 'image', caption = '' } = req.body || {};
  if (!mediaUrl) return res.status(400).json({ error: 'mediaUrl is required' });
  const row = await one(
    `INSERT INTO stories (author_id, media_url, media_type, caption)
     VALUES ($1, $2, $3, $4) RETURNING *`,
    [req.user.id, mediaUrl, mediaType, caption]
  );
  res.status(201).json({ story: mapStory(row) });
}));

router.post('/:id/view', requireAuth, asyncHandler(async (req, res) => {
  await query(
    'INSERT INTO story_views (story_id, viewer_id) VALUES ($1, $2) ON CONFLICT DO NOTHING',
    [req.params.id, req.user.id]
  );
  res.json({ ok: true });
}));

router.get('/:id/views', requireAuth, asyncHandler(async (req, res) => {
  const story = await one('SELECT author_id FROM stories WHERE id = $1', [req.params.id]);
  if (!story) return res.status(404).json({ error: 'Story not found' });
  if (story.author_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const rows = await many(
    `SELECT u.id, u.username, u.full_name, u.avatar_url, sv.viewed_at
     FROM story_views sv JOIN users u ON u.id = sv.viewer_id
     WHERE sv.story_id = $1 ORDER BY sv.viewed_at DESC`,
    [req.params.id]
  );
  res.json({ viewers: rows });
}));

export default router;
