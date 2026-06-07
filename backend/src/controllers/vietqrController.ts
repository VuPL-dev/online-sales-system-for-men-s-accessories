import { Request, Response } from "express";
import prisma from "../prisma";

export const createVietQR = async (req: any, res: Response): Promise<void> => {
  try {
    // Read from process.env INSIDE the function to ensure dotenv.config() has already run
    const BANK_ID = process.env.VIETQR_BANK_ID || "MB"; 
    const ACCOUNT_NO = process.env.VIETQR_ACCOUNT_NO || "95979397939";
    const ACCOUNT_NAME = process.env.VIETQR_ACCOUNT_NAME || "PHAM LAM VU";

    const userId = req.user.id;
    const { address_id, total_amount, payment_method, items } = req.body;

    // 1. Create order in database
    const newOrder = await prisma.order.create({
      data: {
        user_id: userId,
        address_id,
        total_amount,
        payment_method: "BANK_TRANSFER",
        status: "PENDING",
        items: {
          create: items.map((item: any) => ({
            product_id: item.product_id,
            quantity: item.quantity,
            unit_price: item.unit_price,
          })),
        },
      },
    });

    const amount = Number(total_amount);
    const addInfo = `DH${newOrder.id} ${Date.now().toString().slice(-6)}`; // Short transfer description

    // 2. Generate VietQR image URL (no API key needed)
    const qrImageUrl =
      `https://img.vietqr.io/image/${BANK_ID}-${ACCOUNT_NO}-compact2.png` +
      `?amount=${amount}` +
      `&addInfo=${encodeURIComponent(addInfo)}` +
      `&accountName=${encodeURIComponent(ACCOUNT_NAME)}`;

    console.log(
      "[VietQR] Created order:",
      newOrder.id,
      "| Amount:",
      amount,
      "| addInfo:",
      addInfo,
    );
    console.log("[VietQR] QR URL:", qrImageUrl);

    res.status(201).json({
      order_id: newOrder.id,
      amount,
      bank_id: BANK_ID,
      account_no: ACCOUNT_NO,
      account_name: ACCOUNT_NAME,
      transfer_content: addInfo,
      qr_image_url: qrImageUrl,
    });
  } catch (error: any) {
    console.error("[VietQR] Error:", error.message || error);
    res.status(500).json({ error: "Server error", details: error.message });
  }
};

export const confirmVietQRPayment = async (
  req: any,
  res: Response,
): Promise<void> => {
  try {
    const { order_id } = req.body;
    const userId = req.user.id;

    const order = await prisma.order.findUnique({ where: { id: order_id } });
    if (!order) {
      res.status(404).json({ error: "Order not found" });
      return;
    }
    if (order.user_id !== userId) {
      res.status(403).json({ error: "Unauthorized" });
      return;
    }

    // Mark order as PROCESSING (awaiting seller verification)
    await prisma.$transaction([
      prisma.payment.create({
        data: {
          order_id,
          amount: Number(order.total_amount),
          provider: "BANK_TRANSFER",
          status: "PENDING", // Pending until seller verifies
          transaction_id: `VIETQR_${order_id}_${Date.now()}`,
        },
      }),
      prisma.order.update({
        where: { id: order_id },
        data: { status: "PROCESSING" },
      }),
      prisma.notification.create({
        data: {
          user_id: order.user_id!,
          title: "📋 Đơn hàng đang được xác nhận",
          message: `Đơn hàng #${order_id} đã được ghi nhận. Chúng tôi sẽ xác nhận thanh toán và xử lý sớm nhất!`,
        },
      }),
    ]);

    console.log(
      "[VietQR] Order",
      order_id,
      "confirmed by user - set to PROCESSING",
    );
    res
      .status(200)
      .json({
        success: true,
        message: "Đơn hàng đã được xác nhận, vui lòng chờ kiểm tra thanh toán.",
      });
  } catch (error: any) {
    console.error("[VietQR] Confirm error:", error.message || error);
    res.status(500).json({ error: "Server error" });
  }
};
