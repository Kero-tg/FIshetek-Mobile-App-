import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { buildInviteLink, generateShareCode } from '../../utils/shareCode.js';
import * as profilesRepo from './profiles.repository.js';

export function createProfilesService({
  repo = profilesRepo,
  runTransaction = withTransaction,
  shareCodeFn = generateShareCode,
} = {}) {
  return {
    async upsertPatientProfile(userId, payload) {
      let lastErr;
      for (let attempt = 0; attempt < 5; attempt += 1) {
        try {
          return await runTransaction(async (client) => {
            const existing = await repo.findPatientProfile(userId, client);
            const shareCode = existing?.share_code || shareCodeFn();

            const user = await repo.updateUserBasicInfo(
              userId,
              { full_name: payload.full_name },
              client
            );
            const profile = await repo.upsertPatientProfile(
              userId,
              { ...payload, share_code: shareCode },
              client
            );

            return {
              profile: { ...profile, full_name: user?.full_name || payload.full_name },
              share_code: profile.share_code,
              invite_link: buildInviteLink(profile.share_code),
            };
          });
        } catch (err) {
          if (err?.code === '23505' && String(err.constraint || '').includes('share_code')) {
            lastErr = err;
            continue;
          }
          throw err;
        }
      }
      throw lastErr || new AppError(500, ERROR_CODES.INTERNAL_ERROR, 'Could not allocate unique share_code');
    },

    async updatePatientConditions(userId, { conditions, diabetes_type }) {
      const uniqueConditions = [...new Set(conditions)];
      return runTransaction(async (client) => {
        const profile = await repo.findPatientProfile(userId, client);
        if (!profile) {
          throw new AppError(400, ERROR_CODES.BAD_REQUEST, 'Complete patient profile before setting conditions');
        }
        return repo.replacePatientConditions(userId, uniqueConditions, diabetes_type, client);
      });
    },

    async upsertCaregiverProfile(userId, payload) {
      return runTransaction(async (client) => {
        const user = await repo.updateUserBasicInfo(
          userId,
          { full_name: payload.full_name, phone: payload.phone },
          client
        );
        const cg = await repo.upsertCaregiverProfile(userId, payload, client);
        return {
          profile: {
            user_id: userId,
            full_name: user?.full_name || payload.full_name,
            phone: user?.phone || payload.phone,
            relationship: cg.relationship,
            updated_at: cg.updated_at,
          },
        };
      });
    },

    async upsertDoctorProfile(userId, payload) {
      return runTransaction(async (client) => {
        const user = await repo.updateUserBasicInfo(
          userId,
          { full_name: payload.full_name, phone: payload.phone },
          client
        );
        const doc = await repo.upsertDoctorProfile(userId, payload, client);
        return {
          profile: {
            user_id: userId,
            full_name: user?.full_name || payload.full_name,
            phone: user?.phone || payload.phone,
            specialty_clinic: doc.specialty_clinic,
            license_number: doc.license_number,
            updated_at: doc.updated_at,
          },
        };
      });
    },
  };
}

export const profilesService = createProfilesService();
