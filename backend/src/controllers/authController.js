"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.login = exports.verifyEmail = exports.register = void 0;
const express_1 = require("express");
const bcryptjs_1 = __importDefault(require("bcryptjs"));
const jsonwebtoken_1 = __importDefault(require("jsonwebtoken"));
const prisma_1 = __importDefault(require("../prisma"));
const register = async (req, res) => {
    try {
        const { email, password, full_name, phone } = req.body;
        // 1. Check if user exists
        const existingUser = await prisma_1.default.user.findUnique({ where: { email } });
        if (existingUser) {
            res.status(400).json({ error: 'Email already exists' });
            return;
        }
        // 2. Hash password
        const salt = await bcryptjs_1.default.genSalt(10);
        const password_hash = await bcryptjs_1.default.hash(password, salt);
        // 3. Create user
        const newUser = await prisma_1.default.user.create({
            data: {
                email,
                password_hash,
                full_name,
                phone,
            },
        });
        // 4. Generate OTP (6 digits)
        const otp = Math.floor(100000 + Math.random() * 900000).toString();
        const expiresAt = new Date();
        expiresAt.setMinutes(expiresAt.getMinutes() + 10); // Expires in 10 minutes
        await prisma_1.default.otpCode.create({
            data: {
                user_id: newUser.id,
                otp_code: otp,
                type: 'EMAIL_VERIFY',
                expires_at: expiresAt,
            },
        });
        // 5. TODO: Send OTP via Email using nodemailer
        // For now we just log it or return it for testing
        console.log(`Sending OTP ${otp} to ${email}`);
        res.status(201).json({
            message: 'User registered successfully. Please verify your email.',
            userId: newUser.id,
            mock_otp: otp, // Remove in production!
        });
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.register = register;
const verifyEmail = async (req, res) => {
    try {
        const { email, otp } = req.body;
        const user = await prisma_1.default.user.findUnique({ where: { email } });
        if (!user) {
            res.status(404).json({ error: 'User not found' });
            return;
        }
        // Find valid OTP
        const otpRecord = await prisma_1.default.otpCode.findFirst({
            where: {
                user_id: user.id,
                otp_code: String(otp),
                type: 'EMAIL_VERIFY',
                is_used: false,
                expires_at: {
                    gt: new Date(), // not expired
                },
            },
        });
        if (!otpRecord) {
            res.status(400).json({ error: 'Invalid or expired OTP' });
            return;
        }
        // Mark as used and update user
        await prisma_1.default.$transaction([
            prisma_1.default.otpCode.update({
                where: { id: otpRecord.id },
                data: { is_used: true },
            }),
            prisma_1.default.user.update({
                where: { id: user.id },
                data: { is_email_verified: true },
            }),
        ]);
        res.status(200).json({ message: 'Email verified successfully' });
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.verifyEmail = verifyEmail;
const login = async (req, res) => {
    try {
        const { email, password } = req.body;
        const user = await prisma_1.default.user.findUnique({ where: { email } });
        if (!user) {
            res.status(400).json({ error: 'Invalid credentials' });
            return;
        }
        // Check if verified
        if (!user.is_email_verified) {
            res.status(403).json({ error: 'Please verify your email first' });
            return;
        }
        const isMatch = await bcryptjs_1.default.compare(password, user.password_hash);
        if (!isMatch) {
            res.status(400).json({ error: 'Invalid credentials' });
            return;
        }
        const payload = {
            id: user.id,
            email: user.email,
            role: user.role,
        };
        const secret = process.env.JWT_SECRET || 'default_secret';
        const token = jsonwebtoken_1.default.sign(payload, secret, { expiresIn: '1d' });
        res.status(200).json({ token, user: payload });
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.login = login;
//# sourceMappingURL=authController.js.map