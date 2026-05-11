const express = require("express");
const {
  createZone,
  updateZone,
  listZones,
} = require("../controllers/adminController");

const router = express.Router();

router.get("/zones", listZones);
router.post("/zones", createZone);
router.patch("/zones/:zoneId", updateZone);

module.exports = router;
