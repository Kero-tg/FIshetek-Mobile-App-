import { Router } from 'express';
import alertsRoutes from './modules/alerts/alerts.routes.js';
import authRoutes from './modules/auth/auth.routes.js';
import devicesRoutes from './modules/devices/devices.routes.js';
import linksRoutes from './modules/links/links.routes.js';
import notificationsRoutes from './modules/notifications/notifications.routes.js';
import profilesRoutes from './modules/profiles/profiles.routes.js';
import usersRoutes from './modules/users/users.routes.js';
import vitalsRoutes from './modules/vitals/vitals.routes.js';

const router = Router();

router.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'fis7etk-backend' });
});

router.use('/auth', authRoutes);
router.use('/users', usersRoutes);
router.use('/', profilesRoutes);
router.use('/', linksRoutes);
router.use('/vitals', vitalsRoutes);
router.use('/devices', devicesRoutes);
router.use('/alerts', alertsRoutes);
router.use('/notifications', notificationsRoutes);

export default router;
