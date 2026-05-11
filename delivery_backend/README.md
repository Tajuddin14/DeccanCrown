# Deccan Crown Delivery Backend

This Node.js + MongoDB backend powers the location-based delivery flow for the Flutter app.

## Features
- Service area validation by city, zone, and optional pincode
- Distance-based delivery charge calculation
- Zone-aware restaurant filtering
- Delivery partner assignment by nearest available rider
- Order creation and real-time tracking scaffolding
- Admin endpoints for zone management

## Quick start
1. Copy `.env.example` to `.env`
2. Update `MONGODB_URI`
3. Run `npm install`
4. Run `npm start`

## Core APIs
- `POST /api/check-service-area`
- `GET /api/restaurants`
- `POST /api/orders`
- `GET /api/orders/:orderId/tracking`
- `POST /api/admin/zones`
- `PATCH /api/admin/zones/:zoneId`
