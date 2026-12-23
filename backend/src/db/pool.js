import pg from 'pg';
import { env } from '../config/env.js';

const { Pool } = pg;

/**
 * Shared PostgreSQL connection pool.
 * Uses TEST_DATABASE_URL automatically when NODE_ENV === 'test'.
 */
export const pool = new Pool({
  connectionString: env.ACTIVE_DATABASE_URL,
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
});

pool.on('error', (err) => {
  console.error('Unexpected PostgreSQL pool error:', err.message);
});

/**
 * Executes a parameterized SQL query against the shared pool.
 * @param {string} text
 * @param {Array} [params]
 */
export function query(text, params = []) {
  return pool.query(text, params);
}

/**
 * Verifies database connectivity during startup or health probes.
 */
export async function checkDatabaseConnection() {
  await pool.query('SELECT 1');
}

/**
 * Gracefully drains all pool connections.
 */
export async function closePool() {
  await pool.end();
}
