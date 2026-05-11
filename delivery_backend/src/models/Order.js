const mongoose = require("mongoose");

const orderSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
    restaurantId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Restaurant",
      required: true,
    },
    zone: { type: String, required: true, trim: true },
    city: { type: String, required: true, trim: true, default: "Guntur" },
    deliveryPartnerId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "DeliveryPartner",
      default: null,
    },
    dropLocation: {
      latitude: { type: Number, required: true },
      longitude: { type: Number, required: true },
      locality: { type: String, trim: true },
      addressLine: { type: String, trim: true },
    },
    deliveryCharge: { type: Number, required: true },
    etaMinutes: { type: Number, required: true },
    status: {
      type: String,
      enum: [
        "Order placed",
        "Preparing",
        "Picked up",
        "Out for delivery",
        "Delivered",
      ],
      default: "Order placed",
    },
    statusTimeline: {
      type: [
        {
          status: String,
          at: { type: Date, default: Date.now },
        },
      ],
      default: [{ status: "Order placed", at: new Date() }],
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model("Order", orderSchema);
