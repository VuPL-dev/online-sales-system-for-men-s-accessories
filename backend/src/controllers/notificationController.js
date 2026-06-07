"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.markAsRead = exports.getNotifications = void 0;
const express_1 = require("express");
const prisma_1 = __importDefault(require("../prisma"));
const getNotifications = async (req, res) => {
    try {
        const userId = req.user.id;
        const notifications = await prisma_1.default.notification.findMany({
            where: { user_id: userId },
            orderBy: { created_at: 'desc' },
            take: 50,
        });
        res.status(200).json(notifications);
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.getNotifications = getNotifications;
const markAsRead = async (req, res) => {
    try {
        const userId = req.user.id;
        const notificationId = parseInt(req.params.id, 10);
        const notification = await prisma_1.default.notification.findFirst({
            where: { id: notificationId, user_id: userId },
        });
        if (!notification) {
            res.status(404).json({ error: 'Notification not found' });
            return;
        }
        const updated = await prisma_1.default.notification.update({
            where: { id: notificationId },
            data: { is_read: true },
        });
        res.status(200).json(updated);
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.markAsRead = markAsRead;
//# sourceMappingURL=notificationController.js.map