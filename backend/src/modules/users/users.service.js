import { ERROR_CODES } from '../../constants/errorCodes.js';
import { AppError } from '../../utils/appError.js';
import * as usersRepo from './users.repository.js';

export function createUsersService({ repo = usersRepo } = {}) {
  return {
    async setRole(userId, role) {
      const hasProfile = await repo.hasAnyRoleProfile(userId);
      if (hasProfile) {
        throw new AppError(
          409,
          ERROR_CODES.CONFLICT,
          'Cannot change role after a role profile has been created'
        );
      }
      const updated = await repo.updateUserRole(userId, role);
      if (!updated) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'User not found');
      }
      return { role: updated.role };
    },

    async updatePreferences(userId, prefs) {
      const updated = await repo.updatePreferences(userId, prefs);
      if (!updated) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'User not found');
      }
      return { language: updated.language, timezone: updated.timezone };
    },

    async registerPushToken(userId, { fcm_token, platform }) {
      const token = await repo.upsertPushToken({ user_id: userId, fcm_token, platform });
      return { push_token: token };
    },

    async removePushToken(userId, { fcm_token }) {
      await repo.deletePushToken({ user_id: userId, fcm_token });
      return { removed: true };
    },
  };
}

export const usersService = createUsersService();
