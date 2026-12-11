// Serves admin/dist and forwards /api and /uploads to the API.
// Use it on a server that has no nginx site for the admin portal.
import { createServer } from 'node:http';
import { readFile, stat } from 'node:fs/promises';
import path from 'node:path';

const ROOT = path.resolve(process.argv[2] || 'admin/dist');
const PORT = Number(process.env.ADMIN_PORT || 8087);
const API = process.env.API_TARGET || 'http://127.0.0.1:4100';

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.ico': 'image/x-icon',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
};

const isApi = (url) => url.startsWith('/api') || url.startsWith('/uploads');

async function proxy(req, res, body) {
  const headers = { ...req.headers, host: new URL(API).host };
  delete headers['content-length'];
  const upstream = await fetch(API + req.url, { method: req.method, headers, body });
  res.writeHead(upstream.status, Object.fromEntries(upstream.headers));
  res.end(Buffer.from(await upstream.arrayBuffer()));
}

async function serveFile(res, file) {
  const content = await readFile(file);
  res.writeHead(200, { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream' });
  res.end(content);
}

createServer(async (req, res) => {
  try {
    const chunks = [];
    for await (const chunk of req) chunks.push(chunk);
    const body = chunks.length ? Buffer.concat(chunks) : undefined;

    if (isApi(req.url)) return await proxy(req, res, body);

    const urlPath = decodeURIComponent(req.url.split('?')[0]);
    let file = path.join(ROOT, urlPath);
    if (!file.startsWith(ROOT)) {
      res.writeHead(403).end('Forbidden');
      return;
    }
    try {
      const info = await stat(file);
      if (info.isDirectory()) file = path.join(file, 'index.html');
    } catch {
      file = path.join(ROOT, 'index.html');
    }
    await serveFile(res, file);
  } catch (err) {
    console.error('[admin]', err.message);
    if (!res.headersSent) res.writeHead(502, { 'content-type': 'application/json' });
    res.end(JSON.stringify({ error: err.message }));
  }
}).listen(PORT, process.env.HOST || '0.0.0.0', () => {
  console.log(`[admin] http://${process.env.HOST || '0.0.0.0'}:${PORT} -> ${API}`);
});
