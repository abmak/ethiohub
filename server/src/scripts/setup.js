import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { pool } from '../db.js';
import 'dotenv/config';

const here = path.dirname(fileURLToPath(import.meta.url));

export async function runSchema() {
  const sql = await fs.readFile(path.join(here, '..', 'schema.sql'), 'utf8');
  await pool.query(sql);
  console.log('[db] schema applied');
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  runSchema()
    .then(() => pool.end())
    .catch((err) => {
      console.error('[db] setup failed:', err.message);
      process.exit(1);
    });
}
