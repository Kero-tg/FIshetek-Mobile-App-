import { Router } from 'express';
import aiRoutes from './modules/ai/ai.routes.js';
import alertsRoutes from './modules/alerts/alerts.routes.js';
import authRoutes from './modules/auth/auth.routes.js';
import checkinsRoutes from './modules/checkins/checkins.routes.js';
import devicesRoutes from './modules/devices/devices.routes.js';
import doctorRoutes from './modules/doctor/doctor.routes.js';
import lifestyleRoutes from './modules/lifestyle/lifestyle.routes.js';
import linksRoutes from './modules/links/links.routes.js';
import medicationsRoutes from './modules/medications/medications.routes.js';
import notificationsRoutes from './modules/notifications/notifications.routes.js';
import profilesRoutes from './modules/profiles/profiles.routes.js';
import reportsRoutes from './modules/reports/reports.routes.js';
import rewardsRoutes from './modules/rewards/rewards.routes.js';
import symptomsRoutes from './modules/symptoms/symptoms.routes.js';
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
router.use('/medications', medicationsRoutes);
router.use('/checkins', checkinsRoutes);
router.use('/symptoms', symptomsRoutes);
router.use('/lifestyle', lifestyleRoutes);
router.use('/', doctorRoutes);
router.use('/', reportsRoutes);
router.use('/ai', aiRoutes);
router.use('/rewards', rewardsRoutes);

export default router;
