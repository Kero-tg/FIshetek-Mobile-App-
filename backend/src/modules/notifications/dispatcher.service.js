import { ROLES } from '../../constants/enums.js';
import * as linksRepo from '../links/links.repository.js';
import * as notifRepo from './notifications.repository.js';

/**
 * Pluggable Push/SMS dispatcher. In test/dev without external credentials, adapters act safely as no-op loggers.
 */
export function createDispatcherService({
  repo = notifRepo,
  linksRepository = linksRepo,
  sendPushFn = async () => {},
  sendSmsFn = async () => {},
} = {}) {
  async function sendToUser({
    userId,
    targetRole = 'All',
    category,
    title,
    detail,
    metadata = null,
    sendPush = false,
    sendSms = false,
    phone = null,
    client,
  }) {
    const notification = await repo.insertNotification(
      {
        user_id: userId,
        target_role: targetRole,
        category,
        title,
        detail,
        metadata_json: metadata,
      },
      client
    );

    if (sendPush) {
      const tokens = await repo.findPushTokensForUser(userId, client);
      if (tokens.length > 0) {
        await sendPushFn({ userId, tokens, title, detail, category, metadata });
      }
    }

    if (sendSms && phone) {
      await sendSmsFn({ to: phone, message: `${title}: ${detail}` });
    }

    return notification;
  }

  async function notifyLinkedCareTeam(
    patientId,
    {
      category,
      title,
      detail,
      metadata = null,
      includeDoctors = true,
      includeCaregivers = true,
      sendPush = true,
      sendSmsToCaregivers = false,
      client,
    }
  ) {
    const tasks = [];

    if (includeDoctors) {
      const doctors = await linksRepository.listActiveLinkedUsersByRole(
        patientId,
        ROLES.DOCTOR,
        client
      );
      for (const doc of doctors) {
        tasks.push(
          sendToUser({
            userId: doc.user_id,
            targetRole: ROLES.DOCTOR,
            category,
            title,
            detail,
            metadata,
            sendPush,
            sendSms: false,
            client,
          })
        );
      }
    }

    if (includeCaregivers) {
      const caregivers = await linksRepository.listActiveLinkedUsersByRole(
        patientId,
        ROLES.CAREGIVER,
        client
      );
      for (const cg of caregivers) {
        tasks.push(
          sendToUser({
            userId: cg.user_id,
            targetRole: ROLES.CAREGIVER,
            category,
            title,
            detail,
            metadata,
            sendPush,
            sendSms: sendSmsToCaregivers,
            phone: cg.phone,
            client,
          })
        );
      }
    }

    return Promise.all(tasks);
  }

  return { sendToUser, notifyLinkedCareTeam };
}

export const dispatcherService = createDispatcherService();
