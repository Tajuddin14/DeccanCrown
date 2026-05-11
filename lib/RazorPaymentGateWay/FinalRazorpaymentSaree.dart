import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/services/guest_cart_service.dart';
import 'package:auth_test/services/payment_config.dart';

import 'PaymentSuccess.dart';    // ✅ Import OrderTrackingPage

class RazorpayPaymentScreen extends StatefulWidget {
  final String orderId;
  final List<Map<String, dynamic>> selectedSarees;
  final double totalAmount;
  final Function(String paymentId)? onPaymentSuccess;

  const RazorpayPaymentScreen({
    Key? key,
    required this.orderId,
    required this.selectedSarees,
    required this.totalAmount,
    this.onPaymentSuccess,
  }) : super(key: key);

  @override
  _RazorpayPaymentScreenState createState() => _RazorpayPaymentScreenState();
}

class _RazorpayPaymentScreenState extends State<RazorpayPaymentScreen> {
  late Razorpay _razorpay;
  bool _isProcessing = false;
  String? _errorMessage;
  bool _isGuestCheckout = false;

  @override
  void initState() {
    super.initState();
    _initializeRazorpay();
  }

  void _initializeRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    _startPayment();
  }

  void _startPayment() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final phoneNumber = AuthSession.currentPhoneNumber;
      _isGuestCheckout = phoneNumber == null || phoneNumber.isEmpty;
      final razorpayKey = PaymentConfig.razorpayKeyId;
      if (!PaymentConfig.hasConfiguredRazorpayKey || razorpayKey == null) {
        throw Exception("Razorpay key is not configured for this build");
      }

      var options = {
        'key': razorpayKey,
        'amount': (widget.totalAmount * 100).toInt(),
        'name': 'Fashionables',
        'description': 'Payment for Order #${widget.orderId}',
        'external': {'wallets': ['paytm']}
      };

      if (!_isGuestCheckout && phoneNumber != null && phoneNumber.isNotEmpty) {
        options['prefill'] = {'contact': phoneNumber};
        options['readonly'] = {'contact': true};
      }

      _razorpay.open(options);
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _errorMessage = e.toString();
      });
      _showSnackBar("Error: ${e.toString()}", Colors.red);
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    setState(() => _isProcessing = true);

    try {
      String paymentId = response.paymentId ?? "unknown";

      // ✅ Save order details to Firestore 'currentOrders' collection
      try {
        String userPhone = '';
        final phoneNumber = AuthSession.currentPhoneNumber;
        if (phoneNumber != null && phoneNumber.isNotEmpty) {
          userPhone = phoneNumber.startsWith('+91')
              ? phoneNumber.substring(3)
              : phoneNumber;
        }
        final guestSessionId = _isGuestCheckout
            ? await GuestCartService.getOrCreateGuestSessionId()
            : null;
        final firestore = FirebaseFirestore.instance;
        final customerProfile = !_isGuestCheckout && userPhone.isNotEmpty
            ? await _fetchCustomerProfile(firestore, userPhone)
            : const <String, dynamic>{};
        final deliveryAddress = _composeDeliveryAddress(customerProfile);

        final orderData = {
          'orderId':       widget.orderId,
          'paymentId':     paymentId,
          'userPhone':     userPhone,
          'customerPhone': userPhone,
          'guestSessionId': guestSessionId ?? '',
          'checkoutMode': _isGuestCheckout ? 'guest' : 'authenticated',
          'customerName': '${customerProfile['name'] ?? 'Customer'}',
          'deliveryAddress': deliveryAddress,
          'address': deliveryAddress,
          'landmark': '${customerProfile['landmark'] ?? ''}',
          'pinCode': '${customerProfile['pinCode'] ?? ''}',
          'items':         widget.selectedSarees.map((item) => {
            'name':        item['name'] ?? '',
            'price':       item['price'] ?? item['cost'] ?? 0,
            'quantity':    item['quantity'] ?? 1,
            'imageUrl':    item['imageUrl'] ?? (item['image_urls'] != null && (item['image_urls'] as List).isNotEmpty ? item['image_urls'][0] : ''),
            'description': item['description'] ?? '',
          }).toList(),
          'totalAmount':   widget.totalAmount,
          'paymentStatus': 'paid',
          // ✅ Admin updates this field to: 'confirmed' → 'preparing' → 'out_for_delivery' → 'delivered'
          // User app reads this in real-time via a stream
          'orderStatus':   'confirmed',
          'statusHistory': [
            {
              'status':    'confirmed',
              'timestamp': DateTime.now().toIso8601String(),
              'message':   'Order placed and payment confirmed',
            }
          ],
          'createdAt':     FieldValue.serverTimestamp(),
          'updatedAt':     FieldValue.serverTimestamp(),
        };

        // 1️⃣ Save to global 'currentOrders' collection
        await firestore
            .collection('currentOrders')
            .doc(widget.orderId)
            .set(orderData);

        // 2️⃣ Mirror the same live order into global 'orders' so the admin panel
        // and any legacy dashboards read the exact same order contract.
        await firestore
            .collection('orders')
            .doc(widget.orderId)
            .set(orderData, SetOptions(merge: true));

        if (!_isGuestCheckout && userPhone.isNotEmpty) {
          await firestore
              .collection('users')
              .doc(userPhone)
              .collection('Orders')
              .doc(widget.orderId)
              .set(orderData);
        } else if (guestSessionId != null && guestSessionId.isNotEmpty) {
          await firestore
              .collection('guestOrders')
              .doc(widget.orderId)
              .set(orderData);
        }
      } catch (e) {
        print('Error saving order to Firestore: $e');
        // Don't block navigation even if Firestore write fails
      }

      // Call the cart-clearing callback if provided
      if (widget.onPaymentSuccess != null) {
        widget.onPaymentSuccess!(paymentId);
      }

      // ✅ Show success screen briefly, which then auto-navigates to OrderTrackingPage
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => OrderSuccessScreen(
            orderId: widget.orderId,
            amount: widget.totalAmount.toInt(),
          ),
        ),
            (route) => false, // Clear all previous routes
      );
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _errorMessage = e.toString();
      });
      _showSnackBar("Error finalizing payment: ${e.toString()}", Colors.red);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    setState(() {
      _isProcessing = false;
      _errorMessage = "Payment Failed: ${response.message ?? 'Unknown error'}";
    });
    _showSnackBar("Payment Failed: ${response.message}", Colors.red);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _showSnackBar("External Wallet Selected: ${response.walletName}", Colors.orange);
  }

  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins()),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<Map<String, dynamic>> _fetchCustomerProfile(
    FirebaseFirestore firestore,
    String userPhone,
  ) async {
    try {
      final snapshot = await firestore.collection('users').doc(userPhone).get();
      return snapshot.data() ?? const <String, dynamic>{};
    } catch (_) {
      return const <String, dynamic>{};
    }
  }

  String _composeDeliveryAddress(Map<String, dynamic> profile) {
    final segments = [
      '${profile['doorNumber'] ?? ''}'.trim(),
      '${profile['address'] ?? ''}'.trim(),
      '${profile['landmark'] ?? ''}'.trim(),
      '${profile['pinCode'] ?? ''}'.trim(),
    ].where((part) => part.isNotEmpty).toList();
    return segments.isEmpty ? 'Address not available' : segments.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Payment", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFFB5294E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: _isProcessing
            ? Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFB5294E)),
            ),
            const SizedBox(height: 24),
            Text("Processing payment...",
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w500)),
          ],
        )
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _errorMessage != null ? Icons.error_outline : Icons.payment,
              size: 80,
              color: _errorMessage != null ? Colors.red : const Color(0xFFB5294E),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage ?? "Ready for payment",
                style: GoogleFonts.poppins(
                    fontSize: 16, color: _errorMessage != null ? Colors.red : Colors.black),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            if (_errorMessage != null)
              ElevatedButton(
                onPressed: _startPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB5294E),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text("Try Again",
                    style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500)),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Helper classes (unchanged) ───

class OrderConfirmationScreen extends StatelessWidget {
  final String orderId;
  final String paymentId;

  const OrderConfirmationScreen({Key? key, required this.orderId, required this.paymentId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Order Confirmation", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: const Color(0xFFB5294E),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline, color: Colors.green, size: 72),
                  const SizedBox(height: 16),
                  Text("Payment Successful!",
                      style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.green.shade700)),
                  const SizedBox(height: 8),
                  Text("Your order has been placed successfully.",
                      style: GoogleFonts.poppins(fontSize: 16), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  _buildInfoRow("Order ID", orderId),
                  _buildInfoRow("Payment ID", paymentId),
                ],
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB5294E),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                minimumSize: const Size(double.infinity, 50),
              ),
              child: Text("Continue Shopping", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade700)),
          Text(value, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> updateOrderWithPaymentInfo(String orderId, String paymentId) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'paymentId': paymentId,
        'paymentStatus': 'completed',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating order: $e');
      throw e;
    }
  }

  Future<void> updateInventory(List<Map<String, dynamic>> purchasedItems) async {
    WriteBatch batch = _firestore.batch();
    for (var item in purchasedItems) {
      DocumentReference productRef = _firestore.collection('products').doc(item['productId']);
      batch.update(productRef, {
        'quantity': FieldValue.increment(-item['quantity']),
        'soldCount': FieldValue.increment(item['quantity']),
      });
    }
    try {
      await batch.commit();
    } catch (e) {
      print('Error updating inventory: $e');
      throw e;
    }
  }
}



