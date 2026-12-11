import { Router } from 'express';
import { one, many } from '../db.js';
import { requireAuth, optionalAuth } from '../middleware/auth.js';
import { asyncHandler } from '../utils/helpers.js';

const router = Router();

router.get('/event/:eventId', optionalAuth, asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT r.*, u.username, u.full_name, u.avatar_url
     FROM reviews r JOIN users u ON u.id = r.user_id
     WHERE r.event_id = $1 ORDER BY r.created_at DESC LIMIT 100`,
    [req.params.eventId]
  );
  const summary = await one(
    `SELECT round(avg(rating)::numeric, 1) AS rating, count(*)::int AS count FROM reviews WHERE event_id = $1`,
    [req.params.eventId]
  );
  res.json({
    reviews: rows.map((r) => ({
      id: r.id, rating: r.rating, body: r.body, photos: r.photos, isVerified: r.is_verified, createdAt: r.created_at,
      author: { id: r.user_id, username: r.username, fullName: r.full_name, avatarUrl: r.avatar_url },
    })),
    rating: summary.rating ? Number(summary.rating) : null,
    count: summary.count,
  });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const { eventId, rating, body = '', photos = [] } = req.body || {};
  if (!eventId) return res.status(400).json({ error: 'eventId is required' });
  const value = Number(rating);
  if (!(value >= 1 && value <= 5)) return res.status(400).json({ error: 'Rating must be 1 to 5' });

  const attended = await one(
    `SELECT checked_in_at FROM event_registrations WHERE event_id = $1 AND user_id = $2 AND status = 'attending'`,
    [eventId, req.user.id]
  );
  const row = await one(
    `INSERT INTO reviews (event_id, user_id, rating, body, photos, is_verified)
     VALUES ($1, $2, $3, $4, $5, $6)
     ON CONFLICT (event_id, user_id) DO UPDATE
       SET rating = EXCLUDED.rating, body = EXCLUDED.body, photos = EXCLUDED.photos
     RETURNING *`,
    [eventId, req.user.id, value, body, JSON.stringify(photos), Boolean(attended?.checked_in_at)]
  );
  res.status(201).json({ review: row });
}));

export default router;
