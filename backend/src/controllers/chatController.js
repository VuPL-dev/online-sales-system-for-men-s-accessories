"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendMessage = exports.createSession = void 0;
const express_1 = require("express");
const prisma_1 = __importDefault(require("../prisma"));
const createSession = async (req, res) => {
    try {
        const userId = req.user.id;
        const newSession = await prisma_1.default.chatSession.create({
            data: {
                user_id: userId,
            },
        });
        res.status(201).json(newSession);
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.createSession = createSession;
const sendMessage = async (req, res) => {
    try {
        const { session_id, message } = req.body;
        if (!session_id || !message) {
            res.status(400).json({ error: 'Missing session_id or message' });
            return;
        }
        // 1. Save user message
        await prisma_1.default.chatMessage.create({
            data: {
                session_id: session_id,
                sender: 'USER',
                message: message,
            },
        });
        // 2. MOCK AI Response (Since no API Key is provided yet)
        // In a real app, you would call OpenAI / Gemini here
        const aiReply = `Chào bạn, đây là tin nhắn trả lời tự động từ Trợ lý ảo AI. Bạn vừa nói: "${message}" phải không? Tôi có thể giúp gì thêm cho bạn về các loại phụ kiện nam?`;
        // 3. Save AI message
        const aiMessage = await prisma_1.default.chatMessage.create({
            data: {
                session_id: session_id,
                sender: 'AI',
                message: aiReply,
            },
        });
        // 4. Update session updated_at
        await prisma_1.default.chatSession.update({
            where: { id: session_id },
            data: { updated_at: new Date() },
        });
        res.status(200).json(aiMessage);
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.sendMessage = sendMessage;
//# sourceMappingURL=chatController.js.map