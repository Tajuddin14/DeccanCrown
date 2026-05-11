const Zone = require("../models/Zone");

async function createZone(req, res) {
  try {
    const zone = await Zone.create(req.body);
    return res.status(201).json(zone);
  } catch (error) {
    return res.status(500).json({
      message: "Unable to create zone",
      error: error.message,
    });
  }
}

async function updateZone(req, res) {
  try {
    const zone = await Zone.findOneAndUpdate(
      { zoneId: req.params.zoneId },
      req.body,
      { new: true }
    ).lean();

    if (!zone) {
      return res.status(404).json({ message: "Zone not found" });
    }

    return res.json(zone);
  } catch (error) {
    return res.status(500).json({
      message: "Unable to update zone",
      error: error.message,
    });
  }
}

async function listZones(req, res) {
  try {
    const zones = await Zone.find().sort({ name: 1 }).lean();
    return res.json({
      zones,
      heatmapHint:
        "Use order coordinates grouped by zone to render the heatmap in your admin panel.",
    });
  } catch (error) {
    return res.status(500).json({
      message: "Unable to load zones",
      error: error.message,
    });
  }
}

module.exports = {
  createZone,
  updateZone,
  listZones,
};
