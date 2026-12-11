import { one, query } from '../db.js';

export const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

export function slugify(text) {
  const base = String(text)
    .toLowerCase()
    .normalize('NFKD')
    .replace(/[^\w\s-]/g, '')
    .trim()
    .replace(/[\s_-]+/g, '-')
    .slice(0, 60);
  return `${base || 'item'}-${Math.random().toString(36).slice(2, 7)}`;
}

export function parseHashtags(...texts) {
  const found = new Set();
  for (const text of texts) {
    for (const match of String(text || '').matchAll(/#([\p{L}\p{N}_]{2,40})/gu)) {
      found.add(match[1].toLowerCase());
    }
  }
  return [...found];
}

export async function notify(userId, actorId, type, body, entityType = null, entityId = null) {
  if (!userId || userId === actorId) return;
  await query(
    `INSERT INTO notifications (user_id, actor_id, type, body, entity_type, entity_id)
     VALUES ($1, $2, $3, $4, $5, $6)`,
    [userId, actorId, type, body, entityType, entityId]
  );
}

const BADGE_RULES = [
  { code: 'social_explorer', name: 'Social Explorer', points: 50 },
  { code: 'event_enthusiast', name: 'Event Enthusiast', points: 120 },
  { code: 'community_builder', name: 'Community Builder', points: 200 },
  { code: 'networking_champion', name: 'Networking Champion', points: 300 },
  { code: 'active_contributor', name: 'Active Contributor', points: 500 },
];

export async function awardPoints(userId, amount, reason = 'activity') {
  const user = await one(
    'UPDATE users SET points = points + $2 WHERE id = $1 RETURNING points',
    [userId, amount]
  );
  if (!user) return null;

  for (const rule of BADGE_RULES) {
    if (user.points >= rule.points) {
      await query(
        `INSERT INTO user_badges (user_id, badge_id)
         SELECT $1, id FROM badges WHERE code = $2
         ON CONFLICT DO NOTHING`,
        [userId, rule.code]
      );
    }
  }
  await query(
    `INSERT INTO audit_logs (actor_id, action, entity_type, meta)
     VALUES ($1, 'points.awarded', 'user', $2)`,
    [userId, JSON.stringify({ amount, reason })]
  );
  return user.points;
}

export function pagination(req, defaultLimit = 20) {
  const limit = Math.min(parseInt(req.query.limit, 10) || defaultLimit, 100);
  const offset = Math.max(parseInt(req.query.offset, 10) || 0, 0);
  return { limit, offset };
}

export function ticketCode() {
  return `EH-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).slice(2, 8).toUpperCase()}`;
}
