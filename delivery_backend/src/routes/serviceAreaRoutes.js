const express = require("express");
const {
  checkServiceArea,
  getRestaurants,
} = require("../controllers/serviceAreaController");

const router = express.Router();

router.post("/check-service-area", checkServiceArea);
router.get("/restaurants", getRestaurants);

module.exports = router;
