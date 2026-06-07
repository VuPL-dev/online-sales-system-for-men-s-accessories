import { Request, Response } from 'express';
import prisma from '../prisma';
import { createMomoPaymentUrl, verifyMomoSignature } from '../services/momoService';

export const createOrder = async (req: any, res: Response): Promise<void> => {
  try {
    const userId = req.user.id;
    const { address_id, total_amount, payment_method, items } = req.body;

    const newOrder = await prisma.order.create({
      data: {
        user_id: userId,
        address_id,
        total_amount,
        payment_method,
        status: 'PENDING',
        items: {
          create: items.map((item: any) => ({
            product_id: item.product_id,
            quantity: item.quantity,
            unit_price: item.unit_price,
          })),
        },
      },
    });

    res.status(201).json(newOrder);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};

export const getPaymentUrl = async (req: any, res: Response): Promise<void> => {
  try {
    const { order_id } = req.body;

    console.log('[MoMo] Received payment URL request for order_id:', order_id);

    const order = await prisma.order.findUnique({ where: { id: order_id } });
    if (!order) {
      res.status(404).json({ error: 'Order not found' });
      return;
    }

    const orderInfo = `Thanh toan don hang #${order_id}`;
    const amount = Number(order.total_amount);

    // MoMo requires globally unique orderId - append timestamp to avoid duplicates
    const momoOrderId = `${order_id}_${Date.now()}`;

    console.log('[MoMo] Creating payment URL - momoOrderId:', momoOrderId, 'amount:', amount, 'orderInfo:', orderInfo);

    // Call Momo API to generate QR/Payment URL
    const momoResponse = await createMomoPaymentUrl(momoOrderId, amount, orderInfo);
    
    console.log('[MoMo] Full MoMo response:', JSON.stringify(momoResponse, null, 2));

    if (momoResponse && momoResponse.payUrl) {
      res.status(200).json({ 
        paymentUrl: momoResponse.payUrl,
        qrCodeUrl: momoResponse.qrCodeUrl || null,
        deeplink: momoResponse.deeplink || null,
      });
    } else {
      console.error('[MoMo] No payUrl in response. resultCode:', momoResponse?.resultCode, 'message:', momoResponse?.message);
      res.status(400).json({ error: 'Could not generate Momo payment URL', details: momoResponse });
    }
  } catch (error: any) {
    console.error('[MoMo] Error in getPaymentUrl:', error.response?.data || error.message || error);
    res.status(500).json({ error: 'Server error', details: error.response?.data || error.message });
  }
};

export const handlePaymentReturn = async (req: Request, res: Response): Promise<void> => {
  try {
    // Return URL from Momo only redirects user back to app/web
    const { orderId, resultCode, message } = req.query;

    if (!orderId) {
      res.status(400).json({ error: 'Missing orderId' });
      return;
    }

    if (resultCode === '0') {
      res.status(200).send(`<h1>Thanh toán thành công!</h1><p>Mã đơn hàng: ${orderId}</p><p>Vui lòng đợi hệ thống cập nhật tự động.</p><a href="/">Quay lại trang chủ</a>`);
    } else {
      res.status(400).send(`<h1>Thanh toán thất bại!</h1><p>Lý do: ${message}</p><a href="/">Quay lại trang chủ</a>`);
    }
  } catch (error) {
    console.error(error);
    res.status(500).send('<h1>Lỗi hệ thống</h1>');
  }
};

export const handlePaymentNotify = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = req.body;
    
    // Verify signature to make sure the request is truly from Momo
    const isValid = verifyMomoSignature(data);
    if (!isValid) {
      res.status(400).json({ message: 'Invalid signature' });
      return;
    }

    const { orderId, amount, resultCode, transId } = data;
    // orderId format: "dbId_timestamp" - extract the database ID part
    const orderIdNum = parseInt((orderId as string).split('_')[0], 10);
    
    const order = await prisma.order.findUnique({ where: { id: orderIdNum } });
    if (!order) {
      res.status(404).json({ message: 'Order not found' });
      return;
    }

    const paymentStatus = resultCode === 0 ? 'SUCCESS' : 'FAILED';
    const orderStatus = resultCode === 0 ? 'PROCESSING' : 'PENDING';

    await prisma.$transaction([
      prisma.payment.create({
        data: {
          order_id: orderIdNum,
          amount: Number(amount),
          provider: 'MOMO',
          status: paymentStatus,
          transaction_id: transId.toString(),
        },
      }),
      prisma.order.update({
        where: { id: orderIdNum },
        data: { status: orderStatus },
      }),
      prisma.notification.create({
        data: {
          user_id: order.user_id!,
          title: 'Cập nhật Thanh toán',
          message: `Thanh toán Momo cho đơn hàng #${orderIdNum} ${paymentStatus === 'SUCCESS' ? 'thành công' : 'thất bại'}.`,
        }
      })
    ]);

    // Momo requires 204 No Content for successful webhook processing
    res.status(204).send();
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Server error' });
  }
};
