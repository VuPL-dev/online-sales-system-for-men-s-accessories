"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.verifyMomoSignature = exports.createMomoPaymentUrl = void 0;
const axios_1 = __importDefault(require("axios"));
const crypto_1 = __importDefault(require("crypto"));
const createMomoPaymentUrl = async (orderId, amount, orderInfo) => {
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
    const signature = crypto_1.default.createHmac('sha256', secretKey)
        .update(rawSignature)
        .digest('hex');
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
    try {
        const result = await axios_1.default.post(endpoint, requestBody, {
            headers: {
                'Content-Type': 'application/json'
            }
        });
        return result.data;
    }
    catch (error) {
        console.error("Momo API Error:", error.response?.data || error.message);
        throw error;
    }
};
exports.createMomoPaymentUrl = createMomoPaymentUrl;
const verifyMomoSignature = (data) => {
    const { partnerCode, orderId, message, amount, extraData, message: _msg, resultCode, responseTime, requestId, orderInfo, orderType, payType, signature } = data;
    const accessKey = process.env.MOMO_ACCESS_KEY || '';
    const secretKey = process.env.MOMO_SECRET_KEY || '';
    // Data string format must exactly match Momo's requirements for response verification
    const rawSignature = `accessKey=${accessKey}&amount=${amount}&extraData=${extraData}&message=${message}&orderId=${orderId}&orderInfo=${orderInfo}&orderType=${orderType}&partnerCode=${partnerCode}&payType=${payType}&requestId=${requestId}&responseTime=${responseTime}&resultCode=${resultCode}`;
    const expectedSignature = crypto_1.default.createHmac('sha256', secretKey)
        .update(rawSignature)
        .digest('hex');
    return signature === expectedSignature;
};
exports.verifyMomoSignature = verifyMomoSignature;
//# sourceMappingURL=momoService.js.map