import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { pool, closePool } from './pool.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const MIGRATIONS_DIR = path.join(__dirname, 'migrations');

/**
 * Runs all unapplied numbered SQL migrations inside individual transactions.
 * Safe to invoke programmatically from tests or via `npm run db:migrate`.
 * @param {import('pg').Pool} [targetPool]
 */
export async function runMigrations(targetPool = pool) {
  const client = await targetPool.connect();
  try {
    await client.query(`
      CREATE TABLE IF NOT EXISTS schema_migrations (
        filename VARCHAR(255) PRIMARY KEY,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );
    `);

    const files = (await fs.readdir(MIGRATIONS_DIR))
      .filter((f) => f.endsWith('.sql'))
      .sort();

    const { rows: appliedRows } = await client.query(
      'SELECT filename FROM schema_migrations'
    );
    const appliedSet = new Set(appliedRows.map((r) => r.filename));

    const newlyApplied = [];
    for (const filename of files) {
      if (appliedSet.has(filename)) continue;

      const sql = await fs.readFile(path.join(MIGRATIONS_DIR, filename), 'utf8');
      await client.query('BEGIN');
      try {
        await client.query(sql);
        await client.query(
          'INSERT INTO schema_migrations (filename) VALUES ($1)',
          [filename]
        );
        await client.query('COMMIT');
        newlyApplied.push(filename);
      } catch (err) {
        await client.query('ROLLBACK');
        throw new Error(`Migration failed in ${filename}: ${err.message}`, { cause: err });
      }
    }
    return newlyApplied;
  } finally {
    client.release();
  }
}

const isCliEntry = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isCliEntry) {
  runMigrations()
    .then((applied) => {
      console.info(
        applied.length > 0
          ? `Applied migrations: ${applied.join(', ')}`
          : 'All migrations already applied.'
      );
      return closePool();
    })
    .catch(async (err) => {
      console.error(err);
      await closePool();
      process.exit(1);
    });
}
