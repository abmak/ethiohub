import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth, optionalAuth } from '../middleware/auth.js';
import { asyncHandler, notify, awardPoints, parseHashtags, pagination } from '../utils/helpers.js';

const router = Router();

function mapPost(row) {
  if (!row) return null;
  return {
    id: row.id,
    body: row.body,
    media: row.media || [],
    location: row.location,
    hashtags: row.hashtags || [],
    visibility: row.visibility,
    eventId: row.event_id,
    eventTitle: row.event_title || null,
    communityId: row.community_id,
    createdAt: row.created_at,
    author: {
      id: row.author_id,
      username: row.username,
      fullName: row.author_name,
      avatarUrl: row.author_avatar,
      isVerified: row.author_verified,
    },
    likeCount: row.like_count || 0,
    commentCount: row.comment_count || 0,
    shareCount: row.share_count || 0,
    liked: Boolean(row.liked),
    bookmarked: Boolean(row.bookmarked),
  };
}

const POST_SELECT = `
  p.*, u.username, u.full_name AS author_name, u.avatar_url AS author_avatar,
  u.is_verified AS author_verified, e.title AS event_title, e.kind AS event_kind,
  (SELECT count(*) FROM post_likes pl WHERE pl.post_id = p.id)::int AS like_count,
  (SELECT count(*) FROM comments c WHERE c.post_id = p.id)::int AS comment_count,
  EXISTS(SELECT 1 FROM post_likes pl WHERE pl.post_id = p.id AND pl.user_id = $1) AS liked,
  EXISTS(SELECT 1 FROM bookmarks b WHERE b.post_id = p.id AND b.user_id = $1) AS bookmarked
  FROM posts p
  JOIN users u ON u.id = p.author_id
  LEFT JOIN events e ON e.id = p.event_id`;

router.get('/feed', requireAuth, asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req);
  const rows = await many(
    `SELECT ${POST_SELECT}
     WHERE p.visibility = 'public'
        OR p.author_id = $1
        OR (p.visibility = 'followers' AND p.author_id IN (SELECT following_id FROM follows WHERE follower_id = $1))
     ORDER BY p.created_at DESC LIMIT $2 OFFSET $3`,
    [req.user.id, limit, offset]
  );
  res.json({ posts: rows.map(mapPost), nextOffset: offset + rows.length });
}));

router.get('/explore', optionalAuth, asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req, 30);
  const me = req.user?.id || null;
  const q = String(req.query.q || '').trim();
  const tag = String(req.query.hashtag || '').trim().toLowerCase();

  const params = [me];
  let where = ` WHERE p.visibility = 'public'`;
  if (q) {
    params.push(`%${q}%`);
    where += ` AND (p.body ILIKE $${params.length} OR p.location ILIKE $${params.length})`;
  }
  if (tag) {
    params.push(tag);
    where += ` AND $${params.length} = ANY(p.hashtags)`;
  }
  params.push(limit, offset);

  const rows = await many(
    `SELECT ${POST_SELECT} ${where}
     ORDER BY (
       (SELECT count(*) FROM post_likes pl2 WHERE pl2.post_id = p.id)
       + (SELECT count(*) FROM comments c2 WHERE c2.post_id = p.id) * 2
     ) DESC, p.created_at DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  res.json({ posts: rows.map(mapPost) });
}));

router.get('/saved', requireAuth, asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT ${POST_SELECT}
     WHERE p.id IN (SELECT post_id FROM bookmarks WHERE user_id = $1)
     ORDER BY p.created_at DESC LIMIT 50`,
    [req.user.id]
  );
  res.json({ posts: rows.map(mapPost) });
}));

router.get('/:id', requireAuth, asyncHandler(async (req, res) => {
  const row = await one(`SELECT ${POST_SELECT} WHERE p.id = $2`, [req.user.id, req.params.id]);
  if (!row) return res.status(404).json({ error: 'Post not found' });
  const comments = await many(
    `SELECT c.*, u.username, u.full_name, u.avatar_url
     FROM comments c JOIN users u ON u.id = c.author_id
     WHERE c.post_id = $1 ORDER BY c.created_at ASC LIMIT 200`,
    [req.params.id]
  );
  res.json({
    post: mapPost(row),
    comments: comments.map((c) => ({
      id: c.id,
      postId: c.post_id,
      body: c.body,
      parentId: c.parent_id,
      createdAt: c.created_at,
      author: { id: c.author_id, username: c.username, fullName: c.full_name, avatarUrl: c.avatar_url },
    })),
  });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const { body = '', media = [], location = null, eventId = null, communityId = null, visibility = 'public' } = req.body || {};
  if (!String(body).trim() && !(Array.isArray(media) && media.length)) {
    return res.status(400).json({ error: 'Post needs text or media' });
  }
  if (communityId) {
    const member = await one('SELECT 1 FROM community_members WHERE community_id = $1 AND user_id = $2', [communityId, req.user.id]);
    if (!member) return res.status(403).json({ error: 'Join the community first' });
  }
  const hashtags = parseHashtags(body);
  const row = await one(
    `INSERT INTO posts (author_id, body, media, location, hashtags, event_id, community_id, visibility)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING id`,
    [req.user.id, body, JSON.stringify(media), location, hashtags, eventId, communityId, visibility]
  );
  const full = await one(`SELECT ${POST_SELECT} WHERE p.id = $2`, [req.user.id, row.id]);
  await awardPoints(req.user.id, 2, 'post.created');
  for (const hashtag of hashtags.slice(0, 3)) {
    await query(
      `INSERT INTO notifications (user_id, actor_id, type, entity_type, entity_id, body)
       SELECT f.follower_id, $1, 'hashtag', 'post', $2, $3
       FROM follows f WHERE f.following_id = $1 LIMIT 0`,
      [req.user.id, row.id, `#${hashtag}`]
    );
  }
  res.status(201).json({ post: mapPost(full) });
}));

router.post('/:id/like', requireAuth, asyncHandler(async (req, res) => {
  const post = await one('SELECT id, author_id FROM posts WHERE id = $1', [req.params.id]);
  if (!post) return res.status(404).json({ error: 'Post not found' });

  const existing = await one('SELECT 1 FROM post_likes WHERE post_id = $1 AND user_id = $2', [post.id, req.user.id]);
  if (existing) {
    await query('DELETE FROM post_likes WHERE post_id = $1 AND user_id = $2', [post.id, req.user.id]);
    return res.json({ liked: false });
  }
  await query('INSERT INTO post_likes (post_id, user_id) VALUES ($1, $2)', [post.id, req.user.id]);
  await notify(post.author_id, req.user.id, 'like', `${req.user.full_name} liked your post`, 'post', post.id);
  await awardPoints(post.author_id, 1, 'post.liked');
  res.json({ liked: true });
}));

router.get('/:id/comments', asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT c.*, u.username, u.full_name, u.avatar_url
     FROM comments c JOIN users u ON u.id = c.author_id
     WHERE c.post_id = $1 ORDER BY c.created_at ASC LIMIT 200`,
    [req.params.id]
  );
  res.json({
    comments: rows.map((c) => ({
      id: c.id, body: c.body, parentId: c.parent_id, createdAt: c.created_at,
      author: { id: c.author_id, username: c.username, fullName: c.full_name, avatarUrl: c.avatar_url },
    })),
  });
}));

router.post('/:id/comments', requireAuth, asyncHandler(async (req, res) => {
  const body = String(req.body?.body || '').trim();
  if (!body) return res.status(400).json({ error: 'Comment is empty' });
  const post = await one('SELECT id, author_id FROM posts WHERE id = $1', [req.params.id]);
  if (!post) return res.status(404).json({ error: 'Post not found' });

  const row = await one(
    `INSERT INTO comments (post_id, author_id, parent_id, body)
     VALUES ($1, $2, $3, $4) RETURNING *`,
    [post.id, req.user.id, req.body?.parentId || null, body]
  );
  await notify(post.author_id, req.user.id, 'comment', `${req.user.full_name} commented on your post`, 'post', post.id);
  await awardPoints(req.user.id, 1, 'comment.created');
  res.status(201).json({
    comment: {
      id: row.id, body: row.body, parentId: row.parent_id, createdAt: row.created_at,
      author: { id: req.user.id, username: req.user.username, fullName: req.user.full_name, avatarUrl: req.user.avatar_url },
    },
  });
}));

router.post('/:id/bookmark', requireAuth, asyncHandler(async (req, res) => {
  const existing = await one('SELECT 1 FROM bookmarks WHERE post_id = $1 AND user_id = $2', [req.params.id, req.user.id]);
  if (existing) {
    await query('DELETE FROM bookmarks WHERE post_id = $1 AND user_id = $2', [req.params.id, req.user.id]);
    return res.json({ bookmarked: false });
  }
  await query('INSERT INTO bookmarks (post_id, user_id) VALUES ($1, $2)', [req.params.id, req.user.id]);
  res.json({ bookmarked: true });
}));

router.post('/:id/share', requireAuth, asyncHandler(async (req, res) => {
  const post = await one('SELECT id, author_id FROM posts WHERE id = $1', [req.params.id]);
  if (!post) return res.status(404).json({ error: 'Post not found' });
  const target = String(req.body?.userId || '');
  if (target) {
    await notify(target, req.user.id, 'share', `${req.user.full_name} shared a post with you`, 'post', post.id);
  }
  res.json({ shared: true });
}));

router.delete('/:id', requireAuth, asyncHandler(async (req, res) => {
  const post = await one('SELECT author_id FROM posts WHERE id = $1', [req.params.id]);
  if (!post) return res.status(404).json({ error: 'Post not found' });
  if (post.author_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  await query('DELETE FROM posts WHERE id = $1', [req.params.id]);
  res.json({ ok: true });
}));

router.post('/:id/report', requireAuth, asyncHandler(async (req, res) => {
  await query(
    `INSERT INTO reports (reporter_id, target_type, target_id, reason, details)
     VALUES ($1, 'post', $2, $3, $4)`,
    [req.user.id, req.params.id, String(req.body?.reason || 'other'), String(req.body?.details || '')]
  );
  res.status(201).json({ reported: true });
}));

export default router;
