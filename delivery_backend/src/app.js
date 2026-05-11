const express = require("express");
const cors = require("cors");

const serviceAreaRoutes = require("./routes/serviceAreaRoutes");
const orderRoutes = require("./routes/orderRoutes");
const adminRoutes = require("./routes/adminRoutes");

const app = express();

app.use(cors());
app.use(express.json());

app.get("/health", (req, res) => {
  res.json({ ok: true });
});

app.use("/api", serviceAreaRoutes);
app.use("/api", orderRoutes);
app.use("/api/admin", adminRoutes);

module.exports = app;
