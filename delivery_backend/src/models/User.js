const mongoose = require("mongoose");

const savedAddressSchema = new mongoose.Schema(
  {
    label: { type: String, trim: true },
    city: { type: String, trim: true },
    locality: { type: String, trim: true },
    pincode: { type: String, trim: true },
    coordinates: {
      latitude: Number,
      longitude: Number,
    },
  },
  { _id: false }
);

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    phone: { type: String, required: true, trim: true, unique: true },
    savedAddresses: { type: [savedAddressSchema], default: [] },
  },
  { timestamps: true }
);

module.exports = mongoose.model("User", userSchema);
