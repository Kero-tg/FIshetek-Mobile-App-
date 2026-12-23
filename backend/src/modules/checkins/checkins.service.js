import { ALERT_SEVERITIES, ROLES } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import { getLocalDateString } from '../../utils/timezone.js';
import { alertEngineService } from '../alerts/alertEngine.service.js';
import { gamificationService } from '../rewards/gamification.service.js';
import * as checkinsRepo from './checkins.repository.js';

export function createCheckinsService({
  repo = checkinsRepo,
  alertEngine = alertEngineService,
  runTransaction = withTransaction,
  awardPointsFn = (patientId, points, tz, client) =>
    gamificationService.awardActivity(patientId, points, tz, client),
} = {}) {
  return {
    async getQuestions(user) {
      const conditions = await repo.getPatientConditions(user.id);
      const rows = await repo.getQuestionsForConditions(conditions, user.language || 'en');
      const data = rows.map((q) => ({
        question_id: q.question_id,
        condition: q.applies_to.includes('ALL') ? 'All' : q.applies_to.join(', '),
        text: q.text,
        options: q.options,
        red_flag_answer: q.red_flag_answer,
      }));
      return { data };
    },

    async listCheckins(user, query) {
      const targetPatientId = user.role === ROLES.PATIENT ? user.id : query.patient_id;
      const { page, limit, offset } = parsePagination(query);
      const { rows, total } = await repo.listDailyCheckins(targetPatientId, { limit, offset });
      return formatPaginated(rows, total, page, limit);
    },

    async submitCheckin(user, { feeling, answers, note }) {
      const checkinDate = getLocalDateString(new Date(), user.timezone);

      return runTransaction(async (client) => {
        const questionIds = [...new Set(answers.map((a) => a.question_id))];
        const defs = await repo.getRedFlagDefinitions(questionIds, client);
        const defMap = new Map(defs.map((d) => [d.question_id, d]));

        const unknownIds = questionIds.filter((qid) => !defMap.has(qid));
        if (unknownIds.length > 0) {
          throw new AppError(422, ERROR_CODES.VALIDATION_ERROR, 'Invalid check-in question_id', [
            { field: 'answers', issue: `Unknown question_id(s): ${unknownIds.join(', ')}` },
          ]);
        }

        let checkin;
        try {
          checkin = await repo.insertDailyCheckin(
            {
              patient_id: user.id,
              feeling,
              answers_json: answers,
              note: note ?? null,
              checkin_date: checkinDate,
            },
            client
          );
        } catch (err) {
          if (err?.code === '23505') {
            throw new AppError(409, ERROR_CODES.DUPLICATE_CHECKIN, 'Daily check-in already submitted today');
          }
          throw err;
        }

        const matchedRedFlags = answers.filter((a) => {
          const def = defMap.get(a.question_id);
          return def && def.red_flag_answer === a.answer;
        });

        let alertTriggered = null;
        if (matchedRedFlags.length > 0) {
          const ctx = await alertEngine.resolveContext(user.id, client);
          if (ctx) {
            const isCritical = feeling === 'Not well';
            const severity = isCritical ? ALERT_SEVERITIES.CRITICAL : ALERT_SEVERITIES.WARNING;
            const flagIds = matchedRedFlags.map((f) => f.question_id).join(', ');
            const alert = await alertEngine.createAndRouteAlert({
              patientId: user.id,
              patientName: ctx.profile.full_name,
              checkinId: checkin.id,
              severity,
              title: isCritical
                ? 'Critical: Daily check-in red flag'
                : 'Warning: Daily check-in red flag',
              detail: `Feeling "${feeling}" with red flag answer(s): ${flagIds}.`,
              thresholds: ctx.thresholds,
              autoShare: ctx.profile.emergency_alerts_auto_share,
              client,
            });
            alertTriggered = { id: alert.id, severity: alert.severity, title: alert.title };
          }
        }

        const gam = await awardPointsFn(user.id, 15, user.timezone, client);
        return {
          checkin,
          alert_triggered: alertTriggered,
          points_earned: gam.points_earned ?? 15,
        };
      });
    },
  };
}

export const checkinsService = createCheckinsService();
