"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const paymentController_1 = require("../controllers/paymentController");
const authMiddleware_1 = require("../middlewares/authMiddleware");
const router = (0, express_1.Router)();
router.post('/orders', authMiddleware_1.authenticateToken, paymentController_1.createOrder);
router.post('/create-url', authMiddleware_1.authenticateToken, paymentController_1.getPaymentUrl);
router.get('/momo-return', paymentController_1.handlePaymentReturn); // Usually webhook/redirect doesn't have token
router.post('/momo-notify', paymentController_1.handlePaymentNotify); // Server-to-server webhook IPN
exports.default = router;
//# sourceMappingURL=paymentRoutes.js.map