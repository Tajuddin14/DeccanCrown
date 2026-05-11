const Order = require("../models/Order");
const Restaurant = require("../models/Restaurant");
const { assignNearestPartner } = require("../services/assignmentService");
const { resolveZone } = require("../services/zoneService");
const { calculateDeliveryCharge } = require("../services/pricingService");
const { haversineDistanceKm } = require("../services/geo");

async function createOrder(req, res) {
  try {
    const {
      userId,
      restaurantId,
      latitude,
      longitude,
      city,
      locality,
      addressLine,
      pincode,
    } = req.body || {};

    if (!restaurantId || typeof latitude !== "number" || typeof longitude !== "number") {
      return res.status(400).json({ message: "restaurantId and delivery coordinates are required" });
    }

    const restaurant = await Restaurant.findById(restaurantId).lean();
    if (!restaurant) {
      return res.status(404).json({ message: "Restaurant not found" });
    }

    const zone = await resolveZone({ latitude, longitude, city, pincode });
    if (!zone) {
      return res.status(400).json({
        message: "Service not available in this area",
      });
    }

    if (!restaurant.zonesServed.includes(zone.zoneId)) {
      return res.status(400).json({
        message: "Restaurant is not available in the selected zone",
      });
    }

    const deliveryDistanceKm = haversineDistanceKm(
      { latitude, longitude },
      restaurant.location
    );
    const deliveryCharge = calculateDeliveryCharge(deliveryDistanceKm, zone.pricing);
    const etaMinutes = Math.max(
      zone.etaMinutes.min,
      restaurant.prepTimeMinutes + Math.round(deliveryDistanceKm * 3)
    );

    const assignment = await assignNearestPartner({ restaurantId });

    const order = await Order.create({
      userId: userId || null,
      restaurantId,
      zone: zone.zoneId,
      city: zone.city,
      deliveryPartnerId: assignment?.partner?._id || null,
      dropLocation: {
        latitude,
        longitude,
        locality,
        addressLine,
      },
      deliveryCharge,
      etaMinutes,
      status: "Order placed",
      statusTimeline: [{ status: "Order placed", at: new Date() }],
    });

    return res.status(201).json({
      orderId: String(order._id),
      status: order.status,
      deliveryCharge,
      etaMinutes,
      assignedPartner: assignment
        ? {
            id: String(assignment.partner._id),
            distanceToRestaurantKm: Number(assignment.distanceKm.toFixed(2)),
          }
        : null,
      delayMessage: assignment ? null : "No delivery partner is nearby right now. Delivery may be delayed.",
    });
  } catch (error) {
    return res.status(500).json({
      message: "Unable to create order",
      error: error.message,
    });
  }
}

async function getOrderTracking(req, res) {
  try {
    const order = await Order.findById(req.params.orderId)
      .populate("deliveryPartnerId")
      .lean();

    if (!order) {
      return res.status(404).json({ message: "Order not found" });
    }

    return res.json({
      orderId: String(order._id),
      status: order.status,
      timeline: order.statusTimeline,
      deliveryPartner: order.deliveryPartnerId
        ? {
            id: String(order.deliveryPartnerId._id),
            name: order.deliveryPartnerId.name,
            phone: order.deliveryPartnerId.phone,
            currentLocation: order.deliveryPartnerId.currentLocation,
            availability: order.deliveryPartnerId.availability,
          }
        : null,
      etaMinutes: order.etaMinutes,
    });
  } catch (error) {
    return res.status(500).json({
      message: "Unable to fetch tracking details",
      error: error.message,
    });
  }
}

module.exports = {
  createOrder,
  getOrderTracking,
};
