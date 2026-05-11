const DeliveryPartner = require("../models/DeliveryPartner");
const Restaurant = require("../models/Restaurant");
const { haversineDistanceKm } = require("./geo");

async function assignNearestPartner({ restaurantId, maxRadiusKm = 5 }) {
  const restaurant = await Restaurant.findById(restaurantId).lean();
  if (!restaurant) {
    return null;
  }

  const availablePartners = await DeliveryPartner.find({
    availability: "available",
  }).lean();

  let radius = maxRadiusKm;
  while (radius <= 12) {
    const matches = availablePartners
      .map((partner) => ({
        partner,
        distanceKm: haversineDistanceKm(
          restaurant.location,
          partner.currentLocation
        ),
      }))
      .filter((entry) => entry.distanceKm <= radius)
      .sort((a, b) => a.distanceKm - b.distanceKm);

    if (matches.length > 0) {
      return matches[0];
    }
    radius += 2;
  }

  return null;
}

module.exports = {
  assignNearestPartner,
};
