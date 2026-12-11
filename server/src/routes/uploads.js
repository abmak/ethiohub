import { Router } from 'express';
import multer from 'multer';
import path from 'node:path';
import fs from 'node:fs';
import { requireAuth } from '../middleware/auth.js';
import { asyncHandler } from '../utils/helpers.js';

const router = Router();
const uploadDir = path.resolve('uploads');
fs.mkdirSync(uploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase() || '.jpg';
    cb(null, `${Date.now()}-${Math.random().toString(36).slice(2, 9)}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 25 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    const ok = /image\/(jpeg|png|webp|gif)|video\/(mp4|quicktime|webm)|audio\/(mpeg|mp4|ogg|wav)/.test(file.mimetype);
    cb(ok ? null : new Error('Unsupported file type'), ok);
  },
});

const host = (req) => process.env.PUBLIC_BASE_URL || `${req.protocol}://${req.get('host')}`;

router.post('/', requireAuth, upload.single('file'), asyncHandler(async (req, res) => {
  if (!req.file) return res.status(400).json({ error: 'No file uploaded' });
  res.status(201).json({
    url: `${host(req)}/uploads/${req.file.filename}`,
    type: req.file.mimetype.split('/')[0],
    size: req.file.size,
  });
}));

router.post('/multiple', requireAuth, upload.array('files', 8), asyncHandler(async (req, res) => {
  const files = req.files || [];
  res.status(201).json({
    files: files.map((file) => ({
      url: `${host(req)}/uploads/${file.filename}`,
      type: file.mimetype.split('/')[0],
      size: file.size,
    })),
  });
}));

export default router;
