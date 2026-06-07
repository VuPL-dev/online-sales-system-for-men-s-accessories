import { Router } from 'express';
import { createOrder, getPaymentUrl, handlePaymentReturn, handlePaymentNotify } from '../controllers/paymentController';
import { createVietQR, confirmVietQRPayment } from '../controllers/vietqrController';
import { createPayosPayment, handlePayosWebhook, handlePayosReturn } from '../controllers/payosController';
import { authenticateToken } from '../middlewares/authMiddleware';

const router = Router();

// MoMo routes (kept for reference)
router.post('/orders', authenticateToken, createOrder);
router.post('/create-url', authenticateToken, getPaymentUrl);
router.get('/momo-return', handlePaymentReturn);
router.post('/momo-notify', handlePaymentNotify);

// VietQR routes (kept for reference)
router.post('/create-vietqr', authenticateToken, createVietQR);
router.post('/confirm-vietqr', authenticateToken, confirmVietQRPayment);

// PayOS routes
router.post('/create-payos', authenticateToken, createPayosPayment);
router.post('/payos-webhook', handlePayosWebhook);
router.get('/payos-return', handlePayosReturn);
router.get('/payos-cancel', handlePayosReturn);

export default router;
