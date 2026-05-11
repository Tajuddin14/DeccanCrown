require("dotenv").config();

module.exports = {
  port: Number(process.env.PORT || 8080),
  mongoUri:
    process.env.MONGODB_URI || "mongodb://127.0.0.1:27017/deccan_crown_delivery",
  restaurantOrigin: {
    latitude: Number(process.env.RESTAURANT_ORIGIN_LAT || 16.3067),
    longitude: Number(process.env.RESTAURANT_ORIGIN_LNG || 80.4365),
  },
};
