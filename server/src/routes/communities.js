import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth, optionalAuth } from '../middleware/auth.js';
import { asyncHandler, notify, slugify, pagination } from '../utils/helpers.js';

const router = Router();

function mapCommunity(row) {
  return {
    id: row.id,
    name: row.name,
    slug: row.slug,
    description: row.description,
    coverUrl: row.cover_url,
    category: row.category,
    visibility: row.visibility,
    memberCount: row.member_count || 0,
    isMember: Boolean(row.is_member),
    createdAt: row.created_at,
    owner: row.owner_id ? { id: row.owner_id, username: row.owner_username, fullName: row.owner_name } : null,
  };
}

const COMMUNITY_SELECT = `
  c.*, u.username AS owner_username, u.full_name AS owner_name,
  (SELECT count(*) FROM community_members m WHERE m.community_id = c.id)::int AS member_count,
  (vm.user_id IS NOT NULL) AS is_member
  FROM communities c JOIN users u ON u.id = c.owner_id
  LEFT JOIN community_members vm ON vm.community_id = c.id AND vm.user_id = $1`;

router.get('/', optionalAuth, asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req);
  const params = [req.user?.id || null];
  let where = '';
  if (req.query.q) { params.push(`%${req.query.q}%`); where = `WHERE c.name ILIKE $${params.length} OR c.description ILIKE $${params.length}`; }
  if (req.query.category) { params.push(req.query.category); where = `${where ? 'AND' : 'WHERE'} c.category = $${params.length}`; }
  params.push(limit, offset);

  const rows = await many(
    `SELECT ${COMMUNITY_SELECT}
     ${where}
     ORDER BY (SELECT count(*) FROM community_members m3 WHERE m3.community_id = c.id) DESC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  res.json({ communities: rows.map(mapCommunity) });
}));

router.get('/:slug', optionalAuth, asyncHandler(async (req, res) => {
  const row = await one(
    `SELECT ${COMMUNITY_SELECT}
     WHERE c.slug = $2 OR c.id::text = $2`,
    [req.user?.id || null, req.params.slug]
  );
  if (!row) return res.status(404).json({ error: 'Community not found' });

  const [members, posts, events] = await Promise.all([
    many(
      `SELECT u.id, u.username, u.full_name, u.avatar_url, u.profession, m.role
       FROM community_members m JOIN users u ON u.id = m.user_id
       WHERE m.community_id = $1 ORDER BY m.role DESC LIMIT 100`,
      [row.id]
    ),
    many(
      `SELECT p.*, u.username, u.full_name, u.avatar_url,
         (SELECT count(*) FROM post_likes WHERE post_id = p.id)::int AS like_count,
         (SELECT count(*) FROM comments WHERE post_id = p.id)::int AS comment_count
       FROM posts p JOIN users u ON u.id = p.author_id
       WHERE p.community_id = $1 ORDER BY p.created_at DESC LIMIT 50`,
      [row.id]
    ),
    many(`SELECT * FROM events WHERE community_id = $1 ORDER BY starts_at ASC LIMIT 20`, [row.id]).catch(() => []),
  ]);

  res.json({ community: mapCommunity(row), members, posts, events });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const { name, description = '', coverUrl = null, category = 'general', visibility = 'public' } = req.body || {};
  if (!name) return res.status(400).json({ error: 'Name is required' });

  const community = await one(
    `INSERT INTO communities (owner_id, name, slug, description, cover_url, category, visibility)
     VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
    [req.user.id, name, slugify(name), description, coverUrl, category, visibility]
  );
  await query(
    `INSERT INTO community_members (community_id, user_id, role) VALUES ($1, $2, 'admin')`,
    [community.id, req.user.id]
  );
  res.status(201).json({ community: mapCommunity({ ...community, member_count: 1, is_member: true }) });
}));

router.post('/:id/join', requireAuth, asyncHandler(async (req, res) => {
  const community = await one('SELECT * FROM communities WHERE id = $1', [req.params.id]);
  if (!community) return res.status(404).json({ error: 'Community not found' });

  const member = await one('SELECT 1 FROM community_members WHERE community_id = $1 AND user_id = $2', [community.id, req.user.id]);
  if (member) {
    await query('DELETE FROM community_members WHERE community_id = $1 AND user_id = $2', [community.id, req.user.id]);
    return res.json({ joined: false });
  }
  await query('INSERT INTO community_members (community_id, user_id) VALUES ($1, $2)', [community.id, req.user.id]);
  await notify(community.owner_id, req.user.id, 'community_join', `${req.user.full_name} joined ${community.name}`, 'community', community.id);
  res.json({ joined: true });
}));

router.post('/:id/posts', requireAuth, asyncHandler(async (req, res) => {
  const community = await one('SELECT * FROM communities WHERE id = $1', [req.params.id]);
  if (!community) return res.status(404).json({ error: 'Community not found' });
  const member = await one('SELECT 1 FROM community_members WHERE community_id = $1 AND user_id = $2', [community.id, req.user.id]);
  if (!member && community.owner_id !== req.user.id) return res.status(403).json({ error: 'Join the community first' });

  const body = String(req.body?.body || '').trim();
  const media = Array.isArray(req.body?.media) ? req.body.media : [];
  if (!body && !media.length) return res.status(400).json({ error: 'Post needs text or media' });

  const row = await one(
    `INSERT INTO posts (author_id, body, media, community_id, visibility) VALUES ($1, $2, $3, $4, 'public') RETURNING *`,
    [req.user.id, body, JSON.stringify(media), community.id]
  );
  res.status(201).json({ post: row });
}));

router.get('/:id/members', asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT u.id, u.username, u.full_name, u.avatar_url, u.profession, m.role, m.joined_at
     FROM community_members m JOIN users u ON u.id = m.user_id
     WHERE m.community_id = $1 ORDER BY m.role DESC, m.joined_at ASC LIMIT 200`,
    [req.params.id]
  );
  res.json({ members: rows });
}));

router.post('/:id/announce', requireAuth, asyncHandler(async (req, res) => {
  const community = await one('SELECT * FROM communities WHERE id = $1', [req.params.id]);
  if (!community) return res.status(404).json({ error: 'Community not found' });
  const role = await one(
    'SELECT role FROM community_members WHERE community_id = $1 AND user_id = $2',
    [community.id, req.user.id]
  );
  if (!role || !['admin', 'moderator'].includes(role.role)) {
    if (community.owner_id !== req.user.id) return res.status(403).json({ error: 'Admins only' });
  }
  const body = String(req.body?.body || '').trim();
  if (!body) return res.status(400).json({ error: 'Message is empty' });
  await query(
    `INSERT INTO notifications (user_id, actor_id, type, entity_type, entity_id, body)
     SELECT user_id, $1, 'community_announcement', 'community', $2, $3
     FROM community_members WHERE community_id = $2`,
    [req.user.id, community.id, body]
  );
  res.status(201).json({ sent: true });
}));

export default router;
