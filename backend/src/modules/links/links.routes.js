import { Router } from 'express';
import { ROLES } from '../../constants/enums.js';
import { authGuard } from '../../middleware/authGuard.js';
import { roleGuard } from '../../middleware/roleGuard.js';
import { validate } from '../../middleware/validate.js';
import { linksController } from './links.controller.js';
import {
  listLinksPaginationSchema,
  patchPermissionsSchema,
  requestLinkSchema,
  respondLinkSchema,
  revokeLinkSchema,
} from './links.validator.js';

const router = Router();

router.post(
  '/links/request',
  authGuard,
  roleGuard(ROLES.CAREGIVER, ROLES.DOCTOR),
  validate(requestLinkSchema),
  linksController.requestAccess
);

router.get(
  '/links/requests',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(listLinksPaginationSchema),
  linksController.listPendingRequests
);

router.post(
  '/links/requests/:id/respond',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(respondLinkSchema),
  linksController.respondToRequest
);

router.get(
  '/sharing/permissions',
  authGuard,
  roleGuard(ROLES.PATIENT),
  linksController.getSharingPermissions
);

router.patch(
  '/sharing/permissions',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(patchPermissionsSchema),
  linksController.patchSharingPermissions
);

router.delete(
  '/links/:linkId',
  authGuard,
  roleGuard(ROLES.PATIENT),
  validate(revokeLinkSchema),
  linksController.revokeLink
);

router.get(
  '/caregiver/patients',
  authGuard,
  roleGuard(ROLES.CAREGIVER),
  validate(listLinksPaginationSchema),
  linksController.listCaregiverPatients
);

export default router;
