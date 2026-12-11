import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import { createServer } from 'node:http';
import { Server } from 'socket.io';
import jwt from 'jsonwebtoken';
import 'dotenv/config';

import authRoutes from './routes/auth.js';
import userRoutes from './routes/users.js';
import postRoutes from './routes/posts.js';
import storyRoutes from './routes/stories.js';
import eventRoutes from './routes/events.js';
import communityRoutes from './routes/communities.js';
import messageRoutes from './routes/messages.js';
import notificationRoutes from './routes/notifications.js';
import reviewRoutes from './routes/reviews.js';
import adminRoutes from './routes/admin.js';
import uploadRoutes from './routes/uploads.js';
import { pool, query } from './db.js';

const app = express();
const PORT = Number(process.env.ETHIOHUB_PORT || process.env.PORT || 4100);
const HOST = process.env.HOST || '127.0.0.1';

app.use(helmet({ crossOriginResourcePolicy: false }));
app.use(cors({ origin: process.env.CORS_ORIGIN || '*' }));
app.use(express.json({ limit: '5mb' }));
app.use(morgan('dev'));

app.use('/uploads', express.static('uploads'));
app.get('/health', (_req, res) => res.json({ ok: true, service: 'ethiohub-api' }));

app.use('/api/auth', authRoutes);
app.use('/api/users', userRoutes);
app.use('/api/posts', postRoutes);
app.use('/api/stories', storyRoutes);
app.use('/api/events', eventRoutes);
app.use('/api/communities', communityRoutes);
app.use('/api/messages', messageRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/reviews', reviewRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/uploads', uploadRoutes);

app.use((_req, res) => res.status(404).json({ error: 'Not found' }));

app.use((err, _req, res, _next) => {
  console.error('[api]', err.message);
  if (err?.name === 'ZodError') {
    return res.status(400).json({ error: err.issues?.[0]?.message || 'Invalid input' });
  }
  if (err?.code === '23505') return res.status(409).json({ error: 'Already exists' });
  res.status(err.status || 500).json({ error: err.message || 'Server error' });
});

const httpServer = createServer(app);
const io = new Server(httpServer, { cors: { origin: process.env.CORS_ORIGIN || '*' } });
app.set('io', io);

io.use((socket, next) => {
  try {
    const token = socket.handshake.auth?.token;
    const payload = jwt.verify(token, process.env.JWT_SECRET || 'ethiohub-dev-secret');
    socket.userId = payload.sub;
    next();
  } catch {
    next(new Error('unauthorized'));
  }
});

io.on('connection', (socket) => {
  socket.join(`user:${socket.userId}`);
  query('UPDATE users SET last_seen_at = now() WHERE id = $1', [socket.userId]).catch(() => {});

  socket.on('conversation:join', (conversationId) => {
    socket.join(`conversation:${conversationId}`);
  });
  socket.on('conversation:leave', (conversationId) => {
    socket.leave(`conversation:${conversationId}`);
  });
  socket.on('typing', ({ conversationId, name }) => {
    socket.to(`conversation:${conversationId}`).emit('typing', { userId: socket.userId, name, conversationId });
  });
  socket.on('disconnect', () => {
    query('UPDATE users SET last_seen_at = now() WHERE id = $1', [socket.userId]).catch(() => {});
  });
});

httpServer.listen(PORT, HOST, () => {
  console.log(`[api] EthioHub API on http://${HOST}:${PORT}`);
});

const shutdown = async () => {
  httpServer.close();
  await pool.end();
  process.exit(0);
};
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);

export default app;
