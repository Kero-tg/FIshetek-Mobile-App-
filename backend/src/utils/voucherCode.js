import crypto from 'node:crypto';

/**
 * Generates a unique partner voucher code like FSK-A3F9-91C2.
 */
export function generateVoucherCode() {
  const part1 = crypto.randomBytes(2).toString('hex').toUpperCase();
  const part2 = crypto.randomBytes(2).toString('hex').toUpperCase();
  return `FSK-${part1}-${part2}`;
}
