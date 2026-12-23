import { asyncHandler } from '../../utils/asyncHandler.js';
import { reportsService } from './reports.service.js';

export function createReportsController(service = reportsService) {
  return {
    getReport: asyncHandler(async (req, res) => {
      const result = await service.getReport(req.validated.params.id, req.validated.query);
      res.status(200).json(result);
    }),

    exportReport: asyncHandler(async (req, res) => {
      const result = await service.createExport(
        req.user,
        req.validated.params.id,
        req.validated.body
      );
      res.status(200).json(result);
    }),

    downloadExport: asyncHandler(async (req, res) => {
      const exportRow = await service.verifyAndGetExportFile(
        req.user,
        req.validated.params.token
      );
      res.download(exportRow.file_path, `fis7etk-report-${exportRow.range}.${exportRow.format}`);
    }),
  };
}

export const reportsController = createReportsController();
