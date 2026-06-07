import { Request, Response } from 'express';
import prisma from '../prisma';

export const createSession = async (req: any, res: Response): Promise<void> => {
  try {
    const userId = req.user.id;

    const newSession = await prisma.chatSession.create({
      data: {
        user_id: userId,
      },
    });

    res.status(201).json(newSession);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};

export const sendMessage = async (req: any, res: Response): Promise<void> => {
  try {
    const { session_id, message } = req.body;

    if (!session_id || !message) {
      res.status(400).json({ error: 'Missing session_id or message' });
      return;
    }

    // 1. Save user message
    await prisma.chatMessage.create({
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
    const aiMessage = await prisma.chatMessage.create({
      data: {
        session_id: session_id,
        sender: 'AI',
        message: aiReply,
      },
    });

    // 4. Update session updated_at
    await prisma.chatSession.update({
      where: { id: session_id },
      data: { updated_at: new Date() },
    });

    res.status(200).json(aiMessage);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};
