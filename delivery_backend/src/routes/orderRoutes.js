const express = require("express");
const {
  createOrder,
  getOrderTracking,
} = require("../controllers/orderController");

const router = express.Router();

router.post("/orders", createOrder);
router.get("/orders/:orderId/tracking", getOrderTracking);

module.exports = router;
