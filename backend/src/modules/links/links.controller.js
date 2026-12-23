import { asyncHandler } from '../../utils/asyncHandler.js';
import { linksService } from './links.service.js';

export function createLinksController(service = linksService) {
  return {
    requestAccess: asyncHandler(async (req, res) => {
      const result = await service.requestAccess(req.user, req.validated.body.code);
      res.status(201).json(result);
    }),

    listPendingRequests: asyncHandler(async (req, res) => {
      const result = await service.listPendingRequests(req.user.id, req.validated.query);
      res.status(200).json(result);
    }),

    respondToRequest: asyncHandler(async (req, res) => {
      const result = await service.respondToRequest(
        req.user,
        req.validated.params.id,
        req.validated.body.approve
      );
      res.status(200).json(result);
    }),

    getSharingPermissions: asyncHandler(async (req, res) => {
      const result = await service.getSharingPermissions(req.user.id);
      res.status(200).json(result);
    }),

    patchSharingPermissions: asyncHandler(async (req, res) => {
      const result = await service.updateSharingPermissions(req.user.id, req.validated.body);
      res.status(200).json(result);
    }),

    revokeLink: asyncHandler(async (req, res) => {
      const result = await service.revokeLink(req.user.id, req.validated.params.linkId);
      res.status(200).json(result);
    }),

    listCaregiverPatients: asyncHandler(async (req, res) => {
      const result = await service.listCaregiverPatients(req.user.id, req.validated.query);
      res.status(200).json(result);
    }),
  };
}

export const linksController = createLinksController();
