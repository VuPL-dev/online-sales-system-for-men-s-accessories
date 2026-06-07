"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const chatController_1 = require("../controllers/chatController");
const authMiddleware_1 = require("../middlewares/authMiddleware");
const router = (0, express_1.Router)();
router.post('/sessions', authMiddleware_1.authenticateToken, chatController_1.createSession);
router.post('/message', authMiddleware_1.authenticateToken, chatController_1.sendMessage);
exports.default = router;
//# sourceMappingURL=chatRoutes.js.map