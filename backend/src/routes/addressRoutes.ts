import { Router } from 'express';
import { addAddress, getAddresses } from '../controllers/addressController';
import { authenticateToken } from '../middlewares/authMiddleware';

const router = Router();

router.post('/', authenticateToken, addAddress);
router.get('/', authenticateToken, getAddresses);

export default router;
