import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { one, query } from '../db.js';
import { signToken, requireAuth, publicUser } from '../middleware/auth.js';
import { asyncHandler } from '../utils/helpers.js';

const router = Router();

const registerSchema = z.object({
  username: z.string().min(3).max(30).regex(/^[a-zA-Z0-9_.]+$/, 'Invalid username'),
  fullName: z.string().min(2).max(80),
  email: z.string().email().optional().or(z.literal('')),
  phone: z.string().min(7).max(20).optional().or(z.literal('')),
  password: z.string().min(6).max(72),
  accountType: z.enum(['personal', 'professional', 'business', 'organizer', 'community']).default('personal'),
});

router.post('/register', asyncHandler(async (req, res) => {
  const data = registerSchema.parse(req.body);
  const exists = await one('SELECT id FROM users WHERE lower(username) = lower($1)', [data.username]);
  if (exists) return res.status(409).json({ error: 'Username is taken' });

  const passwordHash = await bcrypt.hash(data.password, 10);
  const user = await one(
    `INSERT INTO users (username, full_name, email, phone, password_hash, account_type)
     VALUES ($1, $2, NULLIF($3, ''), NULLIF($4, ''), $5, $6) RETURNING *`,
    [data.username, data.fullName, data.email || '', data.phone || '', passwordHash, data.accountType]
  );
  res.status(201).json({ token: signToken(user), user: publicUser(user) });
}));

router.post('/login', asyncHandler(async (req, res) => {
  const { identifier, password } = req.body || {};
  if (!identifier || !password) return res.status(400).json({ error: 'Identifier and password are required' });

  const user = await one(
    'SELECT * FROM users WHERE lower(username) = lower($1) OR lower(email) = lower($1) OR phone = $1',
    [identifier]
  );
  if (!user || !(await bcrypt.compare(password, user.password_hash))) {
    return res.status(401).json({ error: 'Invalid credentials' });
  }
  if (user.status !== 'active') return res.status(403).json({ error: 'Account suspended' });

  await query('UPDATE users SET last_seen_at = now() WHERE id = $1', [user.id]);
  res.json({ token: signToken(user), user: publicUser(user) });
}));

router.get('/me', requireAuth, asyncHandler(async (req, res) => {
  const counts = await one(
    `SELECT
       (SELECT count(*) FROM follows WHERE following_id = $1)::int AS followers,
       (SELECT count(*) FROM follows WHERE follower_id = $1)::int AS following,
       (SELECT count(*) FROM posts WHERE author_id = $1)::int AS posts,
       (SELECT count(*) FROM event_registrations WHERE user_id = $1 AND status = 'attending')::int AS events,
       (SELECT count(*) FROM connection_requests WHERE receiver_id = $1 AND status = 'pending')::int AS pending_connections`,
    [req.user.id]
  );
  res.json({ user: publicUser(req.user), counts });
}));

router.patch('/me', requireAuth, asyncHandler(async (req, res) => {
  const allowed = {
    fullName: 'full_name',
    bio: 'bio',
    avatarUrl: 'avatar_url',
    coverUrl: 'cover_url',
    location: 'location',
    profession: 'profession',
    interests: 'interests',
    accountType: 'account_type',
    showOnline: 'show_online',
    profilePublic: 'profile_public',
  };
  const sets = [];
  const values = [req.user.id];
  for (const [key, column] of Object.entries(allowed)) {
    if (req.body?.[key] !== undefined) {
      values.push(req.body[key]);
      sets.push(`${column} = $${values.length}`);
    }
  }
  if (!sets.length) return res.json({ user: publicUser(req.user) });
  const user = await one(
    `UPDATE users SET ${sets.join(', ')} WHERE id = $1 RETURNING *`,
    values
  );
  res.json({ user: publicUser(user) });
}));

router.post('/password', requireAuth, asyncHandler(async (req, res) => {
  const { currentPassword, newPassword } = req.body || {};
  if (!newPassword || newPassword.length < 6) return res.status(400).json({ error: 'Password too short' });
  const ok = await bcrypt.compare(currentPassword || '', req.user.password_hash);
  if (!ok) return res.status(400).json({ error: 'Current password is incorrect' });
  const hash = await bcrypt.hash(newPassword, 10);
  await query('UPDATE users SET password_hash = $2 WHERE id = $1', [req.user.id, hash]);
  res.json({ ok: true });
}));

// OTP request (dev delivery: code returned only when DEV_OTP=true)
router.post('/verify/request', asyncHandler(async (req, res) => {
  const identifier = String(req.body?.identifier || '').trim();
  if (!identifier) return res.status(400).json({ error: 'Email or phone is required' });
  const code = String(Math.floor(100000 + Math.random() * 900000));
  await query(
    `INSERT INTO otp_codes (identifier, code, purpose, expires_at)
     VALUES ($1, $2, 'verify', now() + interval '10 minutes')`,
    [identifier, code]
  );
  res.json({ ok: true, ...(process.env.DEV_OTP === 'true' ? { code } : {}) });
}));

router.post('/verify/confirm', asyncHandler(async (req, res) => {
  const { identifier, code } = req.body || {};
  const row = await one(
    `SELECT id FROM otp_codes
     WHERE identifier = $1 AND code = $2 AND expires_at > now()
     ORDER BY created_at DESC LIMIT 1`,
    [identifier, code]
  );
  if (!row) return res.status(400).json({ error: 'Invalid or expired code' });
  await query('DELETE FROM otp_codes WHERE identifier = $1', [identifier]);
  res.json({ verified: true });
}));

export default router;
