import axios from 'axios';
import crypto from 'crypto';

export const createMomoPaymentUrl = async (orderId: string, amount: number, orderInfo: string) => {
  const partnerCode = process.env.MOMO_PARTNER_CODE || '';
  const accessKey = process.env.MOMO_ACCESS_KEY || '';
  const secretKey = process.env.MOMO_SECRET_KEY || '';
  const endpoint = process.env.MOMO_API_ENDPOINT || '';
  const returnUrl = process.env.MOMO_RETURN_URL || '';
  const notifyUrl = process.env.MOMO_NOTIFY_URL || '';

  const requestId = partnerCode + new Date().getTime();
  const requestType = "captureWallet";
  const extraData = "";

  const rawSignature = `accessKey=${accessKey}&amount=${amount}&extraData=${extraData}&ipnUrl=${notifyUrl}&orderId=${orderId}&orderInfo=${orderInfo}&partnerCode=${partnerCode}&redirectUrl=${returnUrl}&requestId=${requestId}&requestType=${requestType}`;

  console.log('[MoMo Service] rawSignature:', rawSignature);

  const signature = crypto.createHmac('sha256', secretKey)
    .update(rawSignature)
    .digest('hex');

  console.log('[MoMo Service] Generated signature:', signature);

  const requestBody = {
    partnerCode,
    partnerName: "Test",
    storeId: "MomoTestStore",
    requestId,
    amount,
    orderId,
    orderInfo,
    redirectUrl: returnUrl,
    ipnUrl: notifyUrl,
    lang: "vi",
    requestType,
    autoCapture: true,
    extraData,
    signature
  };

  console.log('[MoMo Service] Request body:', JSON.stringify(requestBody, null, 2));

  try {
    const result = await axios.post(endpoint, requestBody, {
      headers: {
        'Content-Type': 'application/json'
      }
    });
    console.log('[MoMo Service] Response status:', result.status);
    console.log('[MoMo Service] Response data:', JSON.stringify(result.data, null, 2));
    return result.data;
  } catch (error: any) {
    console.error("[MoMo Service] API Error:", error.response?.status, error.response?.data || error.message);
    throw error;
  }
};

export const verifyMomoSignature = (data: any): boolean => {
  const { partnerCode, orderId, message, amount, extraData, message: _msg, resultCode, responseTime, requestId, orderInfo, orderType, payType, signature } = data;
  const accessKey = process.env.MOMO_ACCESS_KEY || '';
  const secretKey = process.env.MOMO_SECRET_KEY || '';

  // Data string format must exactly match Momo's requirements for response verification
  const rawSignature = `accessKey=${accessKey}&amount=${amount}&extraData=${extraData}&message=${message}&orderId=${orderId}&orderInfo=${orderInfo}&orderType=${orderType}&partnerCode=${partnerCode}&payType=${payType}&requestId=${requestId}&responseTime=${responseTime}&resultCode=${resultCode}`;

  const expectedSignature = crypto.createHmac('sha256', secretKey)
    .update(rawSignature)
    .digest('hex');

  return signature === expectedSignature;
};
