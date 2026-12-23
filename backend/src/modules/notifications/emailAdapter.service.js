import nodemailer from 'nodemailer';
import { env } from '../../config/env.js';

let cachedTransporter = null;

function getTransporter() {
  if (cachedTransporter) return cachedTransporter;
  if (!env.SMTP_HOST || !env.SMTP_USER || !env.SMTP_PASS) {
    return null;
  }

  const useImplicitTls = env.SMTP_SECURE || env.SMTP_PORT === 465;
  cachedTransporter = nodemailer.createTransport({
    host: env.SMTP_HOST,
    port: env.SMTP_PORT,
    secure: useImplicitTls,
    requireTLS: !useImplicitTls,
    auth: {
      user: env.SMTP_USER,
      pass: env.SMTP_PASS,
    },
  });
  return cachedTransporter;
}

/**
 * Sends an email via configured SMTP relay, or acts as a safe no-op in test/unconfigured mode.
 * @param {{ to: string, subject: string, text: string }} payload
 */
export async function sendEmail({ to, subject, text }) {
  if (env.NODE_ENV === 'test') {
    return { delivered: false, mode: 'test-noop' };
  }

  const transporter = getTransporter();
  if (!transporter) {
    return { delivered: false, mode: 'unconfigured-noop' };
  }

  const info = await transporter.sendMail({
    from: env.SMTP_FROM,
    to,
    subject,
    text,
  });
  return { delivered: true, messageId: info.messageId };
}
