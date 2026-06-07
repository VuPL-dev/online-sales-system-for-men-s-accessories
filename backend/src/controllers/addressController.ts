import { Request, Response } from 'express';
import prisma from '../prisma';

export const addAddress = async (req: any, res: Response): Promise<void> => {
  try {
    const userId = req.user.id;
    const { address_line, latitude, longitude, is_default } = req.body;

    if (is_default) {
      // Unset previous default
      await prisma.userAddress.updateMany({
        where: { user_id: userId },
        data: { is_default: false },
      });
    }

    const newAddress = await prisma.userAddress.create({
      data: {
        user_id: userId,
        address_line,
        latitude,
        longitude,
        is_default: is_default || false,
      },
    });

    res.status(201).json(newAddress);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};

export const getAddresses = async (req: any, res: Response): Promise<void> => {
  try {
    const userId = req.user.id;
    const addresses = await prisma.userAddress.findMany({
      where: { user_id: userId },
      orderBy: { is_default: 'desc' },
    });

    res.status(200).json(addresses);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};
