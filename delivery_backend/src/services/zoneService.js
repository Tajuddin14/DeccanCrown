const Zone = require("../models/Zone");
const gunturZones = require("../data/gunturZones");
const { haversineDistanceKm, isPointInPolygon } = require("./geo");

async function ensureSeedZones() {
  const existingCount = await Zone.countDocuments();
  if (existingCount > 0) {
    return;
  }
  await Zone.insertMany(gunturZones);
}

async function resolveZone({ latitude, longitude, city, pincode }) {
  await ensureSeedZones();

  if (String(city || "").trim().toLowerCase() !== "guntur") {
    return null;
  }

  const activeZones = await Zone.find({ active: true }).lean();
  const point = { latitude, longitude };

  for (const zone of activeZones) {
    if (isPointInPolygon(point, zone.polygon)) {
      return zone;
    }
  }

  for (const zone of activeZones) {
    const distance = haversineDistanceKm(point, zone.center);
    if (distance <= (zone.radiusKm || 0)) {
      return zone;
    }
  }

  if (pincode) {
    return (
      activeZones.find((zone) => (zone.pincodeFallback || []).includes(String(pincode))) ||
      null
    );
  }

  return null;
}

module.exports = {
  ensureSeedZones,
  resolveZone,
};
