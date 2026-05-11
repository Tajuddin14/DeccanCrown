function calculateDeliveryCharge(distanceKm, pricing) {
  const baseCharge = pricing?.baseCharge ?? 20;
  const baseDistanceKm = pricing?.baseDistanceKm ?? 2;
  const perKmRate = pricing?.perKmRate ?? 10;

  if (distanceKm <= baseDistanceKm) {
    return baseCharge;
  }

  const extraKm = Math.ceil(distanceKm - baseDistanceKm);
  return baseCharge + extraKm * perKmRate;
}

module.exports = {
  calculateDeliveryCharge,
};
