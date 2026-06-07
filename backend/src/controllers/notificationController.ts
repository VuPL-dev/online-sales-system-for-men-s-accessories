import { Request, Response } from 'express';
import prisma from '../prisma';

export const getNotifications = async (req: any, res: Response): Promise<void> => {
  try {
    const userId = req.user.id;
    const notifications = await prisma.notification.findMany({
      where: { user_id: userId },
      orderBy: { created_at: 'desc' },
      take: 50,
    });

    res.status(200).json(notifications);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};

export const markAsRead = async (req: any, res: Response): Promise<void> => {
  try {
    const userId = req.user.id;
    const notificationId = parseInt(req.params.id, 10);

    const notification = await prisma.notification.findFirst({
      where: { id: notificationId, user_id: userId },
    });

    if (!notification) {
      res.status(404).json({ error: 'Notification not found' });
      return;
    }

    const updated = await prisma.notification.update({
      where: { id: notificationId },
      data: { is_read: true },
    });

    res.status(200).json(updated);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};
