import { Router } from 'express';
import { authGuard } from '../../middleware/authGuard.js';
import { consentGuard } from '../../middleware/consentGuard.js';
import { validate } from '../../middleware/validate.js';
import { reportsController } from './reports.controller.js';
import {
  downloadExportSchema,
  exportReportSchema,
  getReportsSchema,
} from './reports.validator.js';

const router = Router();

router.get(
  '/patients/:id/reports',
  authGuard,
  validate(getReportsSchema),
  consentGuard({ category: 'reports_and_ai', mode: 'read' }),
  reportsController.getReport
);

router.post(
  '/patients/:id/reports/export',
  authGuard,
  validate(exportReportSchema),
  consentGuard({ category: 'reports_and_ai', mode: 'read' }),
  reportsController.exportReport
);

router.get(
  '/reports/exports/:token',
  authGuard,
  validate(downloadExportSchema),
  reportsController.downloadExport
);

export default router;
