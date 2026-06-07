import { Router } from 'express';
import { createSession, sendMessage } from '../controllers/chatController';
import { authenticateToken } from '../middlewares/authMiddleware';

const router = Router();

router.post('/sessions', authenticateToken, createSession);
router.post('/message', authenticateToken, sendMessage);

export default router;
