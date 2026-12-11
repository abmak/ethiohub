import jwt from 'jsonwebtoken';
import { one } from '../db.js';

const SECRET = process.env.JWT_SECRET || 'ethiohub-dev-secret';

export function signToken(user) {
  return jwt.sign({ sub: user.id, role: user.platform_role }, SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });
}

async function readUser(req) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return null;
  try {
    const payload = jwt.verify(token, SECRET);
    const user = await one('SELECT * FROM users WHERE id = $1', [payload.sub]);
    if (!user || user.status !== 'active') return null;
    return user;
  } catch {
    return null;
  }
}

export async function optionalAuth(req, _res, next) {
  req.user = await readUser(req);
  next();
}

export async function requireAuth(req, res, next) {
  req.user = await readUser(req);
  if (!req.user) return res.status(401).json({ error: 'Authentication required' });
  next();
}

export function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.platform_role)) {
      return res.status(403).json({ error: 'Insufficient permissions' });
    }
    next();
  };
}

export function publicUser(u) {
  if (!u) return null;
  return {
    id: u.id,
    username: u.username,
    fullName: u.full_name,
    bio: u.bio,
    avatarUrl: u.avatar_url,
    coverUrl: u.cover_url,
    location: u.location,
    profession: u.profession,
    interests: u.interests || [],
    accountType: u.account_type,
    isVerified: u.is_verified,
    points: u.points,
    platformRole: u.platform_role,
    createdAt: u.created_at,
  };
}
