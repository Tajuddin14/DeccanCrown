const mongoose = require("mongoose");
const app = require("./app");
const config = require("./config");

async function start() {
  try {
    await mongoose.connect(config.mongoUri);
    app.listen(config.port, () => {
      console.log(`Delivery backend running on port ${config.port}`);
    });
  } catch (error) {
    console.error("Failed to start backend", error);
    process.exit(1);
  }
}

start();
