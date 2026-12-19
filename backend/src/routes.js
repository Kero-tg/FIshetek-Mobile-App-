import { Router } from 'express';

const router = Router();

// Module routers will be mounted here as each track ships:
// router.use('/auth', authRoutes);
// router.use('/users', usersRoutes);
// etc.

router.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok', service: 'fis7etk-backend' });
});

export default router;
