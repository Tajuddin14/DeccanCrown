const mongoose = require("mongoose");

const restaurantSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    location: {
      latitude: { type: Number, required: true },
      longitude: { type: Number, required: true },
      address: { type: String, trim: true },
    },
    rating: { type: Number, default: 4.2 },
    prepTimeMinutes: { type: Number, default: 25 },
    zonesServed: { type: [String], default: [] },
    active: { type: Boolean, default: true },
    imageUrl: { type: String, trim: true, default: "" },
    cuisines: { type: [String], default: [] },
  },
  { timestamps: true }
);

module.exports = mongoose.model("Restaurant", restaurantSchema);
