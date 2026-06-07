"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.handlePaymentNotify = exports.handlePaymentReturn = exports.getPaymentUrl = exports.createOrder = void 0;
const express_1 = require("express");
const prisma_1 = __importDefault(require("../prisma"));
const momoService_1 = require("../services/momoService");
const createOrder = async (req, res) => {
    try {
        const userId = req.user.id;
        const { address_id, total_amount, payment_method, items } = req.body;
        const newOrder = await prisma_1.default.order.create({
            data: {
                user_id: userId,
                address_id,
                total_amount,
                payment_method,
                status: 'PENDING',
                items: {
                    create: items.map((item) => ({
                        product_id: item.product_id,
                        quantity: item.quantity,
                        unit_price: item.unit_price,
                    })),
                },
            },
        });
        res.status(201).json(newOrder);
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.createOrder = createOrder;
const getPaymentUrl = async (req, res) => {
    try {
        const { order_id } = req.body;
        const order = await prisma_1.default.order.findUnique({ where: { id: order_id } });
        if (!order) {
            res.status(404).json({ error: 'Order not found' });
            return;
        }
        const orderInfo = `Thanh toan don hang #${order_id}`;
        const amount = Number(order.total_amount);
        // Call Momo API to generate QR/Payment URL
        const momoResponse = await (0, momoService_1.createMomoPaymentUrl)(order_id.toString(), amount, orderInfo);
        if (momoResponse && momoResponse.payUrl) {
            res.status(200).json({ paymentUrl: momoResponse.payUrl });
        }
        else {
            res.status(400).json({ error: 'Could not generate Momo payment URL', details: momoResponse });
        }
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.getPaymentUrl = getPaymentUrl;
const handlePaymentReturn = async (req, res) => {
    try {
        // Return URL from Momo only redirects user back to app/web
        const { orderId, resultCode, message } = req.query;
        if (!orderId) {
            res.status(400).json({ error: 'Missing orderId' });
            return;
        }
        if (resultCode === '0') {
            res.status(200).send(`<h1>Thanh toán thành công!</h1><p>Mã đơn hàng: ${orderId}</p><p>Vui lòng đợi hệ thống cập nhật tự động.</p><a href="/">Quay lại trang chủ</a>`);
        }
        else {
            res.status(400).send(`<h1>Thanh toán thất bại!</h1><p>Lý do: ${message}</p><a href="/">Quay lại trang chủ</a>`);
        }
    }
    catch (error) {
        console.error(error);
        res.status(500).send('<h1>Lỗi hệ thống</h1>');
    }
};
exports.handlePaymentReturn = handlePaymentReturn;
const handlePaymentNotify = async (req, res) => {
    try {
        const data = req.body;
        // Verify signature to make sure the request is truly from Momo
        const isValid = (0, momoService_1.verifyMomoSignature)(data);
        if (!isValid) {
            res.status(400).json({ message: 'Invalid signature' });
            return;
        }
        const { orderId, amount, resultCode, transId } = data;
        const orderIdNum = parseInt(orderId, 10);
        const order = await prisma_1.default.order.findUnique({ where: { id: orderIdNum } });
        if (!order) {
            res.status(404).json({ message: 'Order not found' });
            return;
        }
        const paymentStatus = resultCode === 0 ? 'SUCCESS' : 'FAILED';
        const orderStatus = resultCode === 0 ? 'PROCESSING' : 'PENDING';
        await prisma_1.default.$transaction([
            prisma_1.default.payment.create({
                data: {
                    order_id: orderIdNum,
                    amount: Number(amount),
                    provider: 'MOMO',
                    status: paymentStatus,
                    transaction_id: transId.toString(),
                },
            }),
            prisma_1.default.order.update({
                where: { id: orderIdNum },
                data: { status: orderStatus },
            }),
            prisma_1.default.notification.create({
                data: {
                    user_id: order.user_id,
                    title: 'Cập nhật Thanh toán',
                    message: `Thanh toán Momo cho đơn hàng #${orderIdNum} ${paymentStatus === 'SUCCESS' ? 'thành công' : 'thất bại'}.`,
                }
            })
        ]);
        // Momo requires 204 No Content for successful webhook processing
        res.status(204).send();
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.handlePaymentNotify = handlePaymentNotify;
//# sourceMappingURL=paymentController.js.map