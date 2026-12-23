import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import * as notifRepo from './notifications.repository.js';

export function createNotificationsService({ repo = notifRepo } = {}) {
  return {
    async listForUser(userId, query) {
      const { page, limit, offset } = parsePagination(query);
      const { rows, total, unread_count } = await repo.listNotificationsForUser(userId, {
        limit,
        offset,
      });
      return {
        ...formatPaginated(rows, total, page, limit),
        unread_count,
      };
    },

    async markAllRead(userId) {
      const updated_count = await repo.markAllReadForUser(userId);
      return { updated_count };
    },
  };
}

export const notificationsService = createNotificationsService();
