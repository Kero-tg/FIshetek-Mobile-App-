import { Router } from 'express';
import authRoutes from './modules/auth/auth.routes.js';
import linksRoutes from './modules/links/links.routes.js';
import profilesRoutes from './modules/profiles/profiles.routes.js';
import usersRoutes from './modules/users/users.routes.js';

const router = Router();

router.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'fis7etk-backend' });
});

router.use('/auth', authRoutes);
router.use('/users', usersRoutes);
router.use('/', profilesRoutes);
router.use('/', linksRoutes);

export default router;
