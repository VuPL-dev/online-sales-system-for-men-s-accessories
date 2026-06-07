"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.getAddresses = exports.addAddress = void 0;
const express_1 = require("express");
const prisma_1 = __importDefault(require("../prisma"));
const addAddress = async (req, res) => {
    try {
        const userId = req.user.id;
        const { address_line, latitude, longitude, is_default } = req.body;
        if (is_default) {
            // Unset previous default
            await prisma_1.default.userAddress.updateMany({
                where: { user_id: userId },
                data: { is_default: false },
            });
        }
        const newAddress = await prisma_1.default.userAddress.create({
            data: {
                user_id: userId,
                address_line,
                latitude,
                longitude,
                is_default: is_default || false,
            },
        });
        res.status(201).json(newAddress);
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.addAddress = addAddress;
const getAddresses = async (req, res) => {
    try {
        const userId = req.user.id;
        const addresses = await prisma_1.default.userAddress.findMany({
            where: { user_id: userId },
            orderBy: { is_default: 'desc' },
        });
        res.status(200).json(addresses);
    }
    catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Server error' });
    }
};
exports.getAddresses = getAddresses;
//# sourceMappingURL=addressController.js.map