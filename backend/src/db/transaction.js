import { pool } from './pool.js';

/**
 * Executes work inside an explicit PostgreSQL BEGIN / COMMIT / ROLLBACK transaction.
 * Pass the returned `client` into repository methods so all queries share the transaction.
 * @template T
 * @param {(client: import('pg').PoolClient) => Promise<T>} work
 * @returns {Promise<T>}
 */
export async function withTransaction(work) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await work(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    try {
      await client.query('ROLLBACK');
    } catch (rollbackErr) {
      console.error('Failed to rollback transaction:', rollbackErr.message);
    }
    throw err;
  } finally {
    client.release();
  }
}
