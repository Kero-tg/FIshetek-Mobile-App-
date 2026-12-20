import { pool } from '../../db/pool.js';

export async function insertNotification(
  { user_id, target_role, category, title, detail, metadata_json = null },
  client = pool
) {
  const { rows } = await client.query(
    `INSERT INTO notifications (user_id, target_role, category, title, detail, metadata_json)
     VALUES ($1, $2, $3, $4, $5, $6::jsonb)
     RETURNING *`,
    [
      user_id,
      target_role,
      category,
      title,
      detail,
      metadata_json ? JSON.stringify(metadata_json) : null,
    ]
  );
  return rows[0];
}

export async function listNotificationsForUser(userId, { limit, offset }, client = pool) {
  const { rows } = await client.query(
    `SELECT id, user_id, target_role, category, title, detail, metadata_json, is_read, created_at
     FROM notifications
     WHERE user_id = $1
     ORDER BY created_at DESC
     LIMIT $2 OFFSET $3`,
    [userId, limit, offset]
  );

  const { rows: metaRows } = await client.query(
    `SELECT
       COUNT(*)::int AS total,
       COUNT(*) FILTER (WHERE is_read = FALSE)::int AS unread_count
     FROM notifications
     WHERE user_id = $1`,
    [userId]
  );

  return {
    rows,
    total: metaRows[0]?.total ?? 0,
    unread_count: metaRows[0]?.unread_count ?? 0,
  };
}

export async function markAllReadForUser(userId, client = pool) {
  const { rowCount } = await client.query(
    `UPDATE notifications SET is_read = TRUE WHERE user_id = $1 AND is_read = FALSE`,
    [userId]
  );
  return rowCount;
}

export async function findPushTokensForUser(userId, client = pool) {
  const { rows } = await client.query(
    `SELECT fcm_token, platform FROM push_tokens WHERE user_id = $1`,
    [userId]
  );
  return rows;
}
