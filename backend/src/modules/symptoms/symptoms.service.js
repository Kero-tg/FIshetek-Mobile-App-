import { ALERT_SEVERITIES, ROLES } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import { alertEngineService } from '../alerts/alertEngine.service.js';
import { gamificationService } from '../rewards/gamification.service.js';
import * as vitalsRepo from '../vitals/vitals.repository.js';
import * as symptomsRepo from './symptoms.repository.js';

const LOW_BP_ESCALATION_KEYWORDS = [
  'fainting',
  'confusion',
  'dizziness',
  'severe dizziness',
  'weakness',
  'severe weakness',
];

const HF_ESCALATION_KEYWORDS = ['shortness of breath', 'chest pain'];
const SEVERE_CRITICAL_KEYWORDS = ['chest pain', 'shortness of breath', 'fainting'];

function hasAnyKeyword(symptoms, keywords) {
  const lower = symptoms.map((s) => s.trim().toLowerCase());
  return keywords.some((kw) => lower.some((s) => s.includes(kw)));
}

export function createSymptomsService({
  repo = symptomsRepo,
  vitalsRepository = vitalsRepo,
  alertEngine = alertEngineService,
  runTransaction = withTransaction,
  awardPointsFn = (patientId, points, tz, client) =>
    gamificationService.awardActivity(patientId, points, tz, client),
} = {}) {
  return {
    async listSymptoms(user, query) {
      const targetPatientId = user.role === ROLES.PATIENT ? user.id : query.patient_id;
      const { page, limit, offset } = parsePagination(query);
      const { rows, total } = await repo.listSymptomLogs(targetPatientId, { limit, offset });
      return formatPaginated(rows, total, page, limit);
    },

    async logSymptoms(user, { symptoms, severity, note = null, reading_id = null }) {
      return runTransaction(async (client) => {
        const ctx = await alertEngine.resolveContext(user.id, client);
        if (!ctx) {
          throw new AppError(400, ERROR_CODES.BAD_REQUEST, 'Complete patient profile before logging symptoms');
        }

        let linkedReading = null;
        if (reading_id) {
          linkedReading = await vitalsRepository.findVitalReadingByIdForPatient(
            reading_id,
            user.id,
            client
          );
          if (!linkedReading) {
            throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Referenced vital reading not found');
          }
        }

        const symptomLog = await repo.insertSymptomLog(
          {
            patient_id: user.id,
            reading_id,
            symptoms_json: symptoms,
            severity,
            note,
          },
          client
        );

        let alertTriggered = null;

        if (linkedReading) {
          const isLowBp =
            linkedReading.vital_type === 'bp' &&
            (linkedReading.value_primary < ctx.thresholds.bp_systolic_low ||
              (linkedReading.value_secondary ?? 999) < ctx.thresholds.bp_diastolic_low);

          const escalateLowBp =
            isLowBp && (severity === 'Severe' || hasAnyKeyword(symptoms, LOW_BP_ESCALATION_KEYWORDS));

          const escalateHfWeight =
            linkedReading.vital_type === 'weight' &&
            ctx.conditionsSet.has('HeartFailure') &&
            severity === 'Severe' &&
            hasAnyKeyword(symptoms, HF_ESCALATION_KEYWORDS);

          if (escalateLowBp || escalateHfWeight) {
            const escalated = await alertEngine.escalateReadingAlertToCritical({
              patientId: user.id,
              patientName: ctx.profile.full_name,
              readingId: linkedReading.id,
              symptomLogId: symptomLog.id,
              extraDetail: `Reported symptoms (${severity}): ${symptoms.join(', ')}`,
              fallbackTitle: escalateLowBp
                ? 'Critical: Symptomatic low blood pressure'
                : 'Critical: Heart failure weight gain with severe symptoms',
              fallbackDetail: `${symptoms.join(', ')} (${severity}) linked to recent reading.`,
              thresholds: ctx.thresholds,
              autoShare: ctx.profile.emergency_alerts_auto_share,
              client,
            });
            alertTriggered = {
              id: escalated.id,
              severity: escalated.severity,
              title: escalated.title,
            };
          }
        }

        if (!alertTriggered && severity === 'Severe') {
          const isHighRisk = hasAnyKeyword(symptoms, SEVERE_CRITICAL_KEYWORDS);
          const alertSeverity = isHighRisk ? ALERT_SEVERITIES.CRITICAL : ALERT_SEVERITIES.WARNING;
          const created = await alertEngine.createAndRouteAlert({
            patientId: user.id,
            patientName: ctx.profile.full_name,
            symptomLogId: symptomLog.id,
            severity: alertSeverity,
            title: isHighRisk ? 'Critical: Severe symptom reported' : 'Warning: Severe symptom reported',
            detail: `Reported severe symptoms: ${symptoms.join(', ')}.`,
            thresholds: ctx.thresholds,
            autoShare: ctx.profile.emergency_alerts_auto_share,
            client,
          });
          alertTriggered = { id: created.id, severity: created.severity, title: created.title };
        }

        const gam = await awardPointsFn(user.id, 5, user.timezone, client);

        return {
          symptom_log: symptomLog,
          alert_triggered: alertTriggered,
          points_earned: gam.points_earned ?? 5,
        };
      });
    },
  };
}

export const symptomsService = createSymptomsService();
