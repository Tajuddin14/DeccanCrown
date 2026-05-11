const Restaurant = require("../models/Restaurant");
const { restaurantOrigin } = require("../config");
const { resolveZone } = require("../services/zoneService");
const { calculateDeliveryCharge } = require("../services/pricingService");
const { haversineDistanceKm } = require("../services/geo");

async function checkServiceArea(req, res) {
  try {
    const { latitude, longitude, city, pincode } = req.body || {};
    if (typeof latitude !== "number" || typeof longitude !== "number") {
      return res.status(400).json({
        message: "latitude and longitude are required",
      });
    }

    const zone = await resolveZone({ latitude, longitude, city, pincode });
    if (!zone) {
      if (String(city || "").trim().toLowerCase() === "guntur") {
        const distanceKm = haversineDistanceKm(
          { latitude, longitude },
          restaurantOrigin
        );
        const deliveryCharge = calculateDeliveryCharge(distanceKm, {
          baseCharge: 20,
          baseDistanceKm: 2,
          perKmRate: 10,
        });

        return res.json({
          isServiceable: true,
          zone: req.body?.locality || "Guntur",
          zoneId: "guntur-city",
          deliveryCharge,
          eta: "20-35 mins",
          distanceKm: Number(distanceKm.toFixed(2)),
          city: "Guntur",
        });
      }
      return res.json({
        isServiceable: false,
        zone: null,
        deliveryCharge: null,
        eta: null,
        message: "Service not available in your area",
      });
    }

    const distanceKm = haversineDistanceKm(
      { latitude, longitude },
      restaurantOrigin
    );
    const deliveryCharge = calculateDeliveryCharge(distanceKm, zone.pricing);
    const eta = `${zone.etaMinutes.min}-${zone.etaMinutes.max} mins`;

    return res.json({
      isServiceable: true,
      zone: zone.name,
      zoneId: zone.zoneId,
      deliveryCharge,
      eta,
      distanceKm: Number(distanceKm.toFixed(2)),
      city: zone.city,
    });
  } catch (error) {
    return res.status(500).json({
      message: "Unable to check service area",
      error: error.message,
    });
  }
}

async function getRestaurants(req, res) {
  try {
    const zone = String(req.query.zone || "").trim();
    const restaurants = await Restaurant.find({
      active: true,
      ...(zone ? { zonesServed: zone } : {}),
    })
      .sort({ rating: -1, prepTimeMinutes: 1 })
      .lean();

    return res.json({
      restaurants: restaurants.map((restaurant) => ({
        id: String(restaurant._id),
        name: restaurant.name,
        rating: restaurant.rating,
        prepTimeMinutes: restaurant.prepTimeMinutes,
        zonesServed: restaurant.zonesServed,
        imageUrl: restaurant.imageUrl,
        cuisines: restaurant.cuisines,
      })),
    });
  } catch (error) {
    return res.status(500).json({
      message: "Unable to load restaurants",
      error: error.message,
    });
  }
}

module.exports = {
  checkServiceArea,
  getRestaurants,
};
