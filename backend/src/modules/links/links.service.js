import { DEFAULT_PERMISSIONS } from '../../constants/enums.js';
import { ERROR_CODES } from '../../constants/errorCodes.js';
import { withTransaction } from '../../db/transaction.js';
import { AppError } from '../../utils/appError.js';
import { formatPaginated, parsePagination } from '../../utils/pagination.js';
import { buildInviteLink } from '../../utils/shareCode.js';
import { dispatcherService } from '../notifications/dispatcher.service.js';
import * as linksRepo from './links.repository.js';

export function createLinksService({
  repo = linksRepo,
  runTransaction = withTransaction,
  notifyUser = (payload) => dispatcherService.sendToUser(payload),
} = {}) {
  return {
    async requestAccess(requester, code) {
      const hasProfile = await repo.hasRequesterProfile(requester.id, requester.role);
      if (!hasProfile) {
        throw new AppError(
          400,
          ERROR_CODES.BAD_REQUEST,
          `Complete your ${requester.role} profile before requesting patient access`
        );
      }

      const patient = await repo.findPatientByShareCode(code);
      if (!patient) {
        throw new AppError(404, ERROR_CODES.INVALID_SHARE_CODE, 'Invalid patient share code');
      }

      const activeLink = await repo.findActiveLink(patient.patient_id, requester.id);
      if (activeLink) {
        throw new AppError(409, ERROR_CODES.ALREADY_LINKED, 'You are already linked to this patient');
      }

      const pending = await repo.findPendingRequest(patient.patient_id, requester.id);
      if (pending) {
        throw new AppError(409, ERROR_CODES.CONFLICT, 'A pending link request already exists');
      }

      const created = await repo.createLinkRequest({
        patient_id: patient.patient_id,
        requester_id: requester.id,
        requester_role: requester.role,
      });

      await notifyUser({
        userId: patient.patient_id,
        targetRole: 'Patient',
        category: 'link_request',
        title: `New ${requester.role} link request`,
        detail: `${requester.full_name} wants to access your health data.`,
        metadata: { request_id: created.id, requester_role: requester.role },
        sendPush: true,
      });

      return { status: 'sent', request_id: created.id };
    },

    async listPendingRequests(patientId, query) {
      const { page, limit, offset } = parsePagination(query);
      const { rows, total } = await repo.listPendingRequestsForPatient(patientId, { limit, offset });
      return formatPaginated(rows, total, page, limit);
    },

    async respondToRequest(patient, requestId, approve) {
      const result = await runTransaction(async (client) => {
        const reqRow = await repo.findLinkRequestByIdForPatient(requestId, patient.id, client);
        if (!reqRow) {
          throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Link request not found');
        }
        if (reqRow.status !== 'pending') {
          throw new AppError(409, ERROR_CODES.CONFLICT, 'Link request has already been processed');
        }

        const newStatus = approve ? 'approved' : 'declined';
        await repo.updateLinkRequestStatus(reqRow.id, newStatus, client);

        let linkId = null;
        if (approve) {
          const link = await repo.insertPatientLink(
            {
              patient_id: patient.id,
              linked_user_id: reqRow.requester_id,
              linked_role: reqRow.requester_role,
              permissions_json: DEFAULT_PERMISSIONS,
            },
            client
          );
          linkId = link.id;
        }

        return { reqRow, newStatus, linkId };
      });

      await notifyUser({
        userId: result.reqRow.requester_id,
        targetRole: result.reqRow.requester_role,
        category: 'link_response',
        title: approve ? 'Access request approved' : 'Access request declined',
        detail: approve
          ? `${patient.full_name} approved your access request.`
          : `${patient.full_name} declined your access request.`,
        metadata: { request_id: result.reqRow.id, status: result.newStatus },
        sendPush: true,
      });

      return { status: result.newStatus, link_id: result.linkId };
    },

    async getSharingPermissions(patientId) {
      const result = await repo.getPatientSharingSettings(patientId);
      if (!result) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient profile not found');
      }
      const effectivePermissions =
        result.linkedUsers[0]?.permissions || { ...DEFAULT_PERMISSIONS };

      return {
        share_code: result.profile.share_code,
        invite_link: buildInviteLink(result.profile.share_code),
        emergency_alerts_auto_share: result.profile.emergency_alerts_auto_share,
        permissions: effectivePermissions,
        linked_users: result.linkedUsers,
      };
    },

    async updateSharingPermissions(patientId, { link_id, emergency_alerts_auto_share, permissions }) {
      return runTransaction(async (client) => {
        let autoShare;
        if (emergency_alerts_auto_share !== undefined) {
          autoShare = await repo.updateEmergencyAutoShare(patientId, emergency_alerts_auto_share, client);
        } else {
          const current = await repo.getPatientSharingSettings(patientId, client);
          if (!current) {
            throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Patient profile not found');
          }
          autoShare = current.profile.emergency_alerts_auto_share;
        }

        let updatedPerms = null;
        if (permissions && Object.keys(permissions).length > 0) {
          if (link_id) {
            updatedPerms = await repo.updateSingleLinkPermissions(link_id, patientId, permissions, client);
            if (!updatedPerms) {
              throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Active link not found');
            }
          } else {
            updatedPerms = await repo.updateAllActiveLinkPermissions(patientId, permissions, client);
          }
        } else {
          const currentSettings = await repo.getPatientSharingSettings(patientId, client);
          updatedPerms = currentSettings?.linkedUsers?.[0]?.permissions || null;
        }

        return {
          permissions: updatedPerms || { ...DEFAULT_PERMISSIONS, ...(permissions || {}) },
          emergency_alerts_auto_share: autoShare,
        };
      });
    },

    async revokeLink(patientId, linkId) {
      const revoked = await repo.revokePatientLink(linkId, patientId);
      if (!revoked) {
        throw new AppError(404, ERROR_CODES.NOT_FOUND, 'Active link not found');
      }
      return { revoked: true };
    },

    async listCaregiverPatients(caregiverId, query) {
      const { page, limit, offset } = parsePagination(query);
      const { rows, total } = await repo.listCaregiverPatients(caregiverId, { limit, offset });
      return formatPaginated(rows, total, page, limit);
    },
  };
}

export const linksService = createLinksService();
