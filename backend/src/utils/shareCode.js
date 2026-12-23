import crypto from 'node:crypto';

/**
 * Generates a cryptographically random 6-digit numeric share code string (100000–999999).
 */
export function generateShareCode() {
  return String(crypto.randomInt(100000, 1000000));
}

/**
 * Builds the deep-link invite URI for a patient's share code.
 * @param {string} shareCode
 */
export function buildInviteLink(shareCode) {
  return `fis7etk://link?code=${shareCode}`;
}
