import crypto from 'node:crypto';
import { resolvePlanThresholds } from '../../config/clinicalDefaults.js';
import { PERMISSION_VALUES, ROLES } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { AppError } from '../../utils/appError.js';
import * as linksRepo from '../links/links.repository.js';
import * as medsRepo from '../medications/medications.repository.js';
import { generateExportFile } from './reportExport.service.js';
import * as reportsRepo from './reports.repository.js';

const RANGE_DAYS = {
  daily: 1,
  weekly: 7,
  monthly: 30,
  quarterly: 90,
};

/**
 * Pure report & TIR aggregation helper (exported for unit tests).
 */
export function computeReportMetrics(readings, thresholds, vitalType = 'glucose') {
  if (!readings || readings.length === 0) {
    return {
      series: [],
      average: null,
      highest: null,
      lowest: null,
      tir_percent: null,
      time_below_70_percent: null,
      time_below_54_percent: null,
    };
  }

  let sum = 0;
  let min = Infinity;
  let max = -Infinity;
  let inRange = 0;
  let belowLow = 0;
  let belowCrit = 0;

  const series = readings.map((r) => {
    const val = Number(r.value_primary);
    sum += val;
    if (val < min) min = val;
    if (val > max) max = val;
    if (vitalType === 'glucose') {
      if (val >= thresholds.glucose_low && val <= thresholds.tir_high) inRange += 1;
      if (val < thresholds.glucose_low) belowLow += 1;
      if (val < thresholds.glucose_critical_low) belowCrit += 1;
    }

    const dt = new Date(r.recorded_at);
    return {
      timestamp: dt.toISOString(),
      label: dt.toLocaleDateString('en-US', { month: 'short', day: 'numeric', timeZone: 'UTC' }),
      value: val,
      vital_type: r.vital_type,
    };
  });

  const count = readings.length;
  const isGlucose = vitalType === 'glucose';
  return {
    series,
    average: Number((sum / count).toFixed(1)),
    highest: max,
    lowest: min,
    tir_percent: isGlucose ? Math.round((inRange / count) * 100) : null,
    time_below_70_percent: isGlucose ? Math.round((belowLow / count) * 100) : null,
    time_below_54_percent: isGlucose ? Math.round((belowCrit / count) * 100) : null,
  };
}

export function createReportsService({
  repo = reportsRepo,
  medsRepository = medsRepo,
  linksRepository = linksRepo,
  exportFileFn = generateExportFile,
} = {}) {
  return {
    async getReport(patientId, { range = 'weekly', vital_type = 'glucose' }) {
      const meta = await repo.getPatientReportMeta(patientId);
      if (!meta) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient not found');
      }

      const days = RANGE_DAYS[range] ?? 7;
      const sinceDate = new Date(Date.now() - days * 24 * 60 * 60 * 1000);
      const readings = await repo.getReadingsForWindow(patientId, vital_type, sinceDate);
      const thresholds = resolvePlanThresholds(meta);
      const metrics = computeReportMetrics(readings, thresholds, vital_type);
      const adherence_percent = await medsRepository.calculateAdherencePercent(patientId, days);

      return {
        range,
        ...metrics,
        tir_target_range:
          vital_type === 'glucose'
            ? { low: thresholds.glucose_low, high: thresholds.tir_high }
            : null,
        adherence_percent,
      };
    },

    async createExport(user, patientId, { range = 'weekly', format = 'pdf' }) {
      const meta = await repo.getPatientReportMeta(patientId);
      if (!meta) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient not found');
      }

      const report = await this.getReport(patientId, { range, vital_type: 'glucose' });
      const token = crypto.randomBytes(24).toString('hex');
      const filePath = await exportFileFn({
        token,
        patientName: meta.full_name,
        report: { ...report, format },
      });

      const expiresAt = new Date(Date.now() + 60 * 60 * 1000);
      await repo.insertReportExport({
        token,
        patient_id: patientId,
        requested_by: user.id,
        range,
        format,
        file_path: filePath,
        expires_at: expiresAt,
      });

      return {
        download_url: `/api/v1/reports/exports/${token}`,
        expires_at: expiresAt.toISOString(),
      };
    },

    async verifyAndGetExportFile(user, token) {
      const exportRow = await repo.findValidExportByToken(token);
      if (!exportRow) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Export file not found or expired');
      }

      if (user.role === ROLES.PATIENT) {
        if (exportRow.patient_id !== user.id) {
          throw new AppError(403, ERROR_CODES.FORBIDDEN, 'Cannot download another patient export');
        }
      } else {
        const link = await linksRepository.findActiveLink(exportRow.patient_id, user.id);
        if (!link || link.permissions_json?.reports_and_ai !== PERMISSION_VALUES.ALLOWED) {
          throw new AppError(403, ERROR_CODES.CONSENT_DENIED, 'Access to reports_and_ai is not permitted');
        }
      }

      return exportRow;
    },
  };
}

export const reportsService = createReportsService();
