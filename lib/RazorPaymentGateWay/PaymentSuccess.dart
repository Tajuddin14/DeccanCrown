import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../OrderTracking/FoodTrackingPage.dart';

class OrderSuccessScreen extends StatefulWidget {
  final String orderId;
  final int amount;

  const OrderSuccessScreen({
    Key? key,
    required this.orderId,
    required this.amount,
  }) : super(key: key);

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    // ✅ Auto-navigate to OrderTrackingPage after 2.5 seconds
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) _goToTracking();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToTracking() {
    // ✅ Replace the success screen with tracking page so back won't return here
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => FoodOrderTrackingPage(
          orderId: widget.orderId,
          amount:  widget.amount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated checkmark
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _opacityAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.green.shade50,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.check_circle,
                            color: Colors.green.shade700,
                            size: 100,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              Text(
                "Payment Successful!",
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade700,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              Text(
                "Your order has been placed successfully.",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: Colors.grey.shade700,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // Order summary card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Column(
                  children: [
                    _buildOrderDetailRow(
                      "Order ID",
                      widget.orderId.length > 12
                          ? '${widget.orderId.substring(0, 12)}...'
                          : widget.orderId,
                    ),
                    const SizedBox(height: 12),
                    _buildOrderDetailRow("Amount Paid", "₹${widget.amount}"),
                    const SizedBox(height: 12),
                    _buildOrderDetailRow(
                        "Date", DateTime.now().toString().substring(0, 10)),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Redirecting indicator
              Column(
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor:
                      AlwaysStoppedAnimation<Color>(Color(0xFFB5294E)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Taking you to order tracking...",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Manual tap option
              TextButton(
                onPressed: _goToTracking,
                child: Text(
                  "Track My Order Now →",
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFB5294E),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderDetailRow(String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: GoogleFonts.poppins(
                fontSize: 14, color: Colors.grey.shade700)),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87)),
      ],
    );
  }
}