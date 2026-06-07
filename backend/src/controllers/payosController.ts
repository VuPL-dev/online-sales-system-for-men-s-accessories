import { Request, Response } from "express";
import prisma from "../prisma";
const payosModule = require("@payos/node");
const PayOS = payosModule.PayOS || payosModule; // Handle both named and direct exports

export const createPayosPayment = async (req: any, res: Response): Promise<void> => {
  try {
    const { PAYOS_CLIENT_ID, PAYOS_API_KEY, PAYOS_CHECKSUM_KEY, PAYOS_RETURN_URL, PAYOS_CANCEL_URL } = process.env;
    
    if (!PAYOS_CLIENT_ID || !PAYOS_API_KEY || !PAYOS_CHECKSUM_KEY) {
      res.status(500).json({ error: "Missing PayOS configuration" });
      return;
    }

    const payos = new PayOS({
      clientId: PAYOS_CLIENT_ID,
      apiKey: PAYOS_API_KEY,
      checksumKey: PAYOS_CHECKSUM_KEY
    });

    const userId = req.user.id;
    const { address_id, total_amount, payment_method, items } = req.body;

    // 1. Create order in database
    const newOrder = await prisma.order.create({
      data: {
        user_id: userId,
        address_id,
        total_amount,
        payment_method: "BANK_TRANSFER", // Keeping this as BANK_TRANSFER since PayOS is a bank transfer gateway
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
    // PayOS requires orderCode to be a number. We can use the database ID directly, or generate a unique timestamp
    // The maximum value is 9007199254740991. Let's use Date.now() + orderId to ensure uniqueness across test runs
    const orderCode = Number(String(Date.now()).slice(-6) + String(newOrder.id)); 

    const body = {
      orderCode: orderCode,
      amount: amount,
      description: `Thanh toan DH ${newOrder.id}`,
      items: items.map((item: any) => ({
        name: `Product ${item.product_id || 'Item'}`,
        quantity: item.quantity,
        price: item.unit_price
      })),
      returnUrl: PAYOS_RETURN_URL || "http://localhost:5000/api/payment/payos-return",
      cancelUrl: PAYOS_CANCEL_URL || "http://localhost:5000/api/payment/payos-cancel"
    };

    // 2. Call PayOS to create payment link
    const paymentLinkRes = await payos.paymentRequests.create(body);

    console.log("[PayOS] Created order:", newOrder.id, "orderCode:", orderCode);
    console.log("[PayOS] Checkout URL:", paymentLinkRes.checkoutUrl);

    // Save the mapping between our DB order ID and PayOS orderCode
    await prisma.payment.create({
      data: {
        order_id: newOrder.id,
        amount: amount,
        provider: "PAYOS",
        status: "PENDING",
        transaction_id: orderCode.toString(),
      },
    });

    res.status(201).json({
      order_id: newOrder.id,
      checkoutUrl: paymentLinkRes.checkoutUrl,
      orderCode: orderCode,
    });
  } catch (error: any) {
    console.error("[PayOS] Error creating payment:", error.message || error);
    res.status(500).json({ error: "Server error", details: error.message });
  }
};

export const handlePayosWebhook = async (req: Request, res: Response): Promise<void> => {
  try {
    const { PAYOS_CLIENT_ID, PAYOS_API_KEY, PAYOS_CHECKSUM_KEY } = process.env;
    const payos = new PayOS({
      clientId: PAYOS_CLIENT_ID!,
      apiKey: PAYOS_API_KEY!,
      checksumKey: PAYOS_CHECKSUM_KEY!
    });

    // Verify the webhook data using PayOS SDK
    const webhookData = payos.webhooks.verify(req.body);
    console.log("[PayOS] Webhook received for orderCode:", webhookData.orderCode);

    if (webhookData.code === "00") {
      // Payment successful
      const orderCodeStr = webhookData.orderCode.toString();
      
      const payment = await prisma.payment.findFirst({
        where: { transaction_id: orderCodeStr, provider: "PAYOS" }
      });

      if (!payment) {
        console.error("[PayOS] Could not find payment record for orderCode:", orderCodeStr);
        res.status(404).json({ error: "Payment not found" });
        return;
      }

      const orderId = payment.order_id;

      await prisma.$transaction([
        prisma.payment.update({
          where: { id: payment.id },
          data: { status: "SUCCESS" },
        }),
        prisma.order.update({
          where: { id: orderId },
          data: { status: "SUCCESS" }, // Since it's fully paid automatically
        }),
        prisma.notification.create({
          data: {
            user_id: (await prisma.order.findUnique({ where: { id: orderId } }))!.user_id!,
            title: "✅ Thanh toán thành công",
            message: `Đơn hàng #${orderId} đã được thanh toán thành công qua PayOS.`,
          },
        }),
      ]);
      console.log(`[PayOS] Order ${orderId} marked as SUCCESS via Webhook.`);
    }

    res.status(200).json({ success: true });
  } catch (error: any) {
    console.error("[PayOS] Webhook error:", error.message || error);
    // PayOS expects 200 even on error to stop retrying, but we can return 400 if verification fails
    res.status(400).json({ error: "Invalid webhook" });
  }
};

export const handlePayosReturn = async (req: Request, res: Response): Promise<void> => {
  try {
    const { orderCode, status, cancel } = req.query;
    
    if (cancel === "true" || status === "CANCELLED") {
      res.status(200).send(`
        <html>
          <head><meta name="viewport" content="width=device-width, initial-scale=1.0"></head>
          <body style="font-family: sans-serif; text-align: center; padding-top: 50px; background-color: #f8f9fa;">
            <h2 style="color: #d9534f;">Thanh toán đã hủy</h2>
            <p>Mã giao dịch: ${orderCode}</p>
            <button onclick="window.close()" style="padding: 10px 20px; background: #333; color: white; border: none; border-radius: 5px; margin-top: 20px;">Đóng</button>
          </body>
        </html>
      `);
      return;
    }

    if (status === "PAID") {
      res.status(200).send(`
        <html>
          <head><meta name="viewport" content="width=device-width, initial-scale=1.0"></head>
          <body style="font-family: sans-serif; text-align: center; padding-top: 50px; background-color: #f8f9fa;">
            <h2 style="color: #5cb85c;">Thanh toán thành công!</h2>
            <p>Mã giao dịch: ${orderCode}</p>
            <p>Hệ thống đang tự động xử lý đơn hàng.</p>
            <button onclick="window.close()" style="padding: 10px 20px; background: #333; color: white; border: none; border-radius: 5px; margin-top: 20px;">Đóng</button>
          </body>
        </html>
      `);
      return;
    }

    res.status(200).send("Trạng thái giao dịch: " + status);
  } catch (error) {
    console.error(error);
    res.status(500).send("<h1>Lỗi hệ thống</h1>");
  }
};
