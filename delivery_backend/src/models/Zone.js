const mongoose = require("mongoose");

const pointSchema = new mongoose.Schema(
  {
    latitude: { type: Number, required: true },
    longitude: { type: Number, required: true },
  },
  { _id: false }
);

const zoneSchema = new mongoose.Schema(
  {
    zoneId: { type: String, required: true, unique: true, trim: true },
    name: { type: String, required: true, trim: true },
    city: { type: String, required: true, trim: true, default: "Guntur" },
    state: { type: String, required: true, trim: true, default: "Andhra Pradesh" },
    polygon: { type: [[Number]], default: [] },
    center: { type: pointSchema, required: true },
    radiusKm: { type: Number, default: 2 },
    pincodeFallback: { type: [String], default: [] },
    active: { type: Boolean, default: true },
    pricing: {
      baseCharge: { type: Number, default: 20 },
      baseDistanceKm: { type: Number, default: 2 },
      perKmRate: { type: Number, default: 10 },
    },
    etaMinutes: {
      min: { type: Number, default: 20 },
      max: { type: Number, default: 30 },
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model("Zone", zoneSchema);
