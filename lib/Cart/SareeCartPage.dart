import 'package:auth_test/Verification.dart';
import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/services/guest_cart_service.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';

import '../RazorPaymentGateWay/FinalRazorpaymentSaree.dart';

class SareeCartPage extends StatefulWidget {
  final bool isLoggedIn;

  const SareeCartPage({Key? key, required this.isLoggedIn}) : super(key: key);

  @override
  State<SareeCartPage> createState() => _SareeCartPageState();
}

class _SareeCartPageState extends State<SareeCartPage>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;

  List<Map<String, dynamic>> _cartItems = [];
  bool _isLoading = true;
  bool _isAuthenticated = false;
  String _userPhone = '';
  double _totalAmount = 0;

  Map<String, int> _cartSnapshot() {
    final snapshot = <String, int>{};
    for (final item in _cartItems) {
      final id = (item['id'] ?? '').toString();
      if (id.isEmpty) continue;
      snapshot[id] = (item['quantity'] ?? 1) is num
          ? ((item['quantity'] ?? 1) as num).toInt()
          : int.tryParse('${item['quantity'] ?? 1}') ?? 1;
    }
    return snapshot;
  }

  void _recalculateCartState() {
    var total = 0.0;
    for (final item in _cartItems) {
      final quantity = (item['quantity'] ?? 1) is num
          ? ((item['quantity'] ?? 1) as num).toInt()
          : int.tryParse('${item['quantity'] ?? 1}') ?? 1;
      total += _readPrice(item) * quantity;
    }
    _totalAmount = total;
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _isAuthenticated = widget.isLoggedIn;
    _checkAuthAndFetchCart();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _checkAuthAndFetchCart() async {
    final userPhone = AuthSession.currentUserDocId;
    if (mounted) {
      setState(() {
        _isAuthenticated = userPhone != null && widget.isLoggedIn;
      });
    }
    await _fetchUserCartItems();
  }

  Future<void> _fetchUserCartItems() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final userPhone = AuthSession.currentUserDocId;
      if (userPhone == null || userPhone.isEmpty || !_isAuthenticated) {
        final guestItems = await GuestCartService.getItems();
        var total = 0.0;
        for (final item in guestItems) {
          total += _readPrice(item) * (item['quantity'] ?? 1).toInt();
        }
        if (!mounted) return;
        setState(() {
          _userPhone = '';
          _cartItems = guestItems;
          _totalAmount = total;
          _isLoading = false;
        });
        _animationController.forward(from: 0);
        return;
      }

      _userPhone = userPhone;
      final cartSnapshot = await _firestore
          .collection('users')
          .doc(_userPhone)
          .collection('cart')
          .get();

      final items = <Map<String, dynamic>>[];
      var total = 0.0;

      for (final doc in cartSnapshot.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        final isMetadataDoc = doc.id == 'metadata' ||
            doc.id == 'init' ||
            data['initialized'] == true ||
            data['dummy'] == true;
        if (isMetadataDoc) continue;

        data['id'] = doc.id;
        final price = _readPrice(data);
        final quantity = (data['quantity'] ?? 1).toInt();
        total += price * quantity;
        items.add(data);
      }

      if (!mounted) return;
      setState(() {
        _cartItems = items;
        _totalAmount = total;
        _isLoading = false;
      });
      _animationController.forward(from: 0);
    } catch (e) {
      _showMessage('Error loading your cart');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _removeItemFromCart(String itemId) async {
    final itemIndex = _cartItems.indexWhere(
      (item) => (item['id'] ?? '').toString() == itemId,
    );
    if (itemIndex < 0) return;

    final removedItem = Map<String, dynamic>.from(_cartItems[itemIndex]);
    if (mounted) {
      setState(() {
        _cartItems = List<Map<String, dynamic>>.from(_cartItems)..removeAt(itemIndex);
        _recalculateCartState();
      });
    }

    try {
      if (_isAuthenticated && _userPhone.isNotEmpty) {
        await _firestore
            .collection('users')
            .doc(_userPhone)
            .collection('cart')
            .doc(itemId)
            .delete();
      } else {
        await GuestCartService.removeItem(itemId);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cartItems = List<Map<String, dynamic>>.from(_cartItems)
            ..insert(itemIndex, removedItem);
          _recalculateCartState();
        });
      }
      _showMessage('Error removing item');
    }
  }

  Future<void> _updateQuantity(String itemId, int newQty) async {
    final itemIndex = _cartItems.indexWhere(
      (item) => (item['id'] ?? '').toString() == itemId,
    );
    if (itemIndex < 0) return;
    final previousItem = Map<String, dynamic>.from(_cartItems[itemIndex]);

    try {
      if (newQty <= 0) {
        await _removeItemFromCart(itemId);
        return;
      }
      if (mounted) {
        setState(() {
          _cartItems = List<Map<String, dynamic>>.from(_cartItems);
          _cartItems[itemIndex] = {
            ..._cartItems[itemIndex],
            'quantity': newQty,
          };
          _recalculateCartState();
        });
      }

      if (_isAuthenticated && _userPhone.isNotEmpty) {
        await _firestore
            .collection('users')
            .doc(_userPhone)
            .collection('cart')
            .doc(itemId)
            .update({
          'quantity': newQty,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await GuestCartService.updateQuantity(itemId, newQty);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cartItems = List<Map<String, dynamic>>.from(_cartItems);
          _cartItems[itemIndex] = previousItem;
          _recalculateCartState();
        });
      }
      _showMessage('Error updating quantity');
    }
  }

  Future<void> _clearCart() async {
    final previousItems = _cartItems
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
    try {
      if (mounted) {
        setState(() {
          _cartItems = [];
          _recalculateCartState();
        });
      }
      if (_isAuthenticated && _userPhone.isNotEmpty) {
        final cartSnapshot = await _firestore
            .collection('users')
            .doc(_userPhone)
            .collection('cart')
            .get();
        for (final doc in cartSnapshot.docs) {
          await doc.reference.delete();
        }
      } else {
        await GuestCartService.clear();
      }
      if (!mounted) return;
      Navigator.pop(context, _cartSnapshot());
      _showMessage('Cart cleared');
    } catch (_) {
      if (mounted) {
        setState(() {
          _cartItems = previousItems;
          _recalculateCartState();
        });
      }
      _showMessage('Unable to clear cart');
    }
  }

  void _showMessage(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: PremiumTheme.text,
      textColor: Colors.white,
    );
  }

  void _proceedToCheckout() {
    if (_cartItems.isEmpty) {
      _showMessage('Your cart is empty');
      return;
    }

    final orderId = 'ORD${DateTime.now().millisecondsSinceEpoch}';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RazorpayPaymentScreen(
          orderId: orderId,
          selectedSarees: _cartItems,
          totalAmount: _totalAmount,
          onPaymentSuccess: (paymentId) async {
            if (_isAuthenticated && _userPhone.isNotEmpty) {
              for (final item in _cartItems) {
                await _firestore
                    .collection('users')
                    .doc(_userPhone)
                    .collection('cart')
                    .doc(item['id'])
                    .delete();
              }
            } else {
              await GuestCartService.clear();
            }
          },
        ),
      ),
    );
  }

  double _readPrice(Map<String, dynamic> data) {
    for (final key in ['price', 'cost', 'amount', 'salePrice']) {
      final value = data[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.replaceAll(RegExp(r'[^0-9.]'), ''));
        if (parsed != null) return parsed;
      }
    }
    return 0;
  }

  String _priceTag(double value) => 'Rs ${value.toStringAsFixed(0)}';

  @override
  Widget build(BuildContext context) {
    return PopScope<Map<String, int>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _cartSnapshot());
      },
      child: Scaffold(
        backgroundColor: PremiumTheme.bg,
        body: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.accent),
                  ),
                )
              : FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      Expanded(
                        child: RefreshIndicator(
                          color: PremiumTheme.accent,
                          onRefresh: _fetchUserCartItems,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                            children: [
                              _buildTopShell(),
                              const SizedBox(height: 18),
                              if (_cartItems.isEmpty)
                                _buildEmptyState()
                              else ...[
                                _buildSummaryStrip(),
                                const SizedBox(height: 18),
                                ..._cartItems.map(_buildCartCard),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (_cartItems.isNotEmpty) _buildCheckoutPanel(),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildTopShell() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: PremiumTheme.heroBgGradient,
        border: Border.all(color: PremiumTheme.border),
        boxShadow: PremiumTheme.heroShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context, _cartSnapshot()),
            style: IconButton.styleFrom(
              backgroundColor: PremiumTheme.surfaceRaised,
              foregroundColor: PremiumTheme.text,
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your cart', style: PremiumTheme.titleStyle(size: 24)),
                const SizedBox(height: 6),
                Text(
                  _cartItems.isEmpty
                      ? 'Add premium picks from the menu and they will appear here.'
                      : 'Review items, update quantities, and checkout with the same premium flow.',
                  style: PremiumTheme.bodyStyle(size: 12),
                ),
              ],
            ),
          ),
          if (_cartItems.isNotEmpty)
            IconButton(
              onPressed: _showClearCartDialog,
              style: IconButton.styleFrom(
                backgroundColor: PremiumTheme.surfaceRaised,
                foregroundColor: PremiumTheme.danger,
              ),
              icon: const Icon(Icons.delete_sweep_rounded),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip() {
    final totalItems = _cartItems.fold<int>(
      0,
      (runningTotal, item) => runningTotal + ((item['quantity'] ?? 1) as num).toInt(),
    );

    return Row(
      children: [
        Expanded(
          child: _metricCard(
            'Items',
            '$totalItems',
            Icons.shopping_bag_outlined,
            PremiumTheme.accent,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _metricCard(
            'Total',
            _priceTag(_totalAmount),
            Icons.receipt_long_outlined,
            PremiumTheme.success,
          ),
        ),
      ],
    );
  }

  Widget _metricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(label, style: PremiumTheme.bodyStyle(size: 12)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PremiumTheme.titleStyle(size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildCartCard(Map<String, dynamic> item) {
    final title = (item['name'] ?? item['title'] ?? 'Menu item').toString();
    final subtitle = (item['description'] ?? item['subtitle'] ?? 'Freshly prepared').toString();
    final imageUrl = (item['imageUrl'] ??
            (item['image_urls'] is List && (item['image_urls'] as List).isNotEmpty
                ? (item['image_urls'] as List).first
                : ''))
        .toString();
    final quantity = ((item['quantity'] ?? 1) as num).toInt();
    final price = _readPrice(item);
    final itemId = (item['id'] ?? title).toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(24)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 96,
              height: 96,
              child: _CartImage(imageUrl: imageUrl),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PremiumTheme.titleStyle(size: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PremiumTheme.bodyStyle(size: 12),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: PremiumTheme.surfaceRaised,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _priceTag(price),
                        style: PremiumTheme.bodyStyle(
                          size: 11,
                          weight: FontWeight.w700,
                          color: PremiumTheme.accentSoft,
                        ),
                      ),
                    ),
                    _QuantityStepper(
                      quantity: quantity,
                      onMinus: () => _updateQuantity(itemId, quantity - 1),
                      onPlus: () => _updateQuantity(itemId, quantity + 1),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Subtotal',
                      style: PremiumTheme.bodyStyle(size: 11),
                    ),
                    const Spacer(),
                    Text(
                      _priceTag(price * quantity),
                      style: PremiumTheme.titleStyle(
                        size: 14,
                        color: PremiumTheme.text,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _removeItemFromCart(itemId),
                    style: TextButton.styleFrom(
                      foregroundColor: PremiumTheme.danger,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(
                      'Remove',
                      style: PremiumTheme.bodyStyle(
                        size: 11,
                        weight: FontWeight.w700,
                        color: PremiumTheme.danger,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutPanel() {
    final itemCount = _cartItems.fold<int>(
      0,
      (runningTotal, item) => runningTotal + ((item['quantity'] ?? 1) as num).toInt(),
    );

    return Container(
      decoration: BoxDecoration(
        color: PremiumTheme.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: PremiumTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: PremiumTheme.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ready to checkout',
                          style: PremiumTheme.titleStyle(size: 18),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$itemCount item${itemCount == 1 ? '' : 's'} in your cart',
                          style: PremiumTheme.bodyStyle(size: 12),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _priceTag(_totalAmount),
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: PremiumTheme.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _checkoutInfo('Subtotal', _priceTag(_totalAmount))),
                  const SizedBox(width: 12),
                  Expanded(child: _checkoutInfo('Delivery', 'Free')),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: PremiumTheme.accentGradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _proceedToCheckout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      'Proceed to Checkout',
                      style: PremiumTheme.bodyStyle(
                        size: 14,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  _TrustChip(icon: Icons.lock_outline_rounded, label: 'Secure payment'),
                  _TrustChip(icon: Icons.verified_user_outlined, label: 'Verified orders'),
                  _TrustChip(icon: Icons.delivery_dining_outlined, label: 'Fast delivery'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _checkoutInfo(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PremiumTheme.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PremiumTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: PremiumTheme.bodyStyle(size: 11)),
          const SizedBox(height: 6),
          Text(value, style: PremiumTheme.titleStyle(size: 15)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: PremiumTheme.cardDecoration(radius: BorderRadius.circular(28)),
      child: Column(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0x33FF7A18), Color(0x22FF512F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: PremiumTheme.accent,
              size: 40,
            ),
          ),
          const SizedBox(height: 18),
          Text('Your cart is empty', style: PremiumTheme.titleStyle(size: 22)),
          const SizedBox(height: 8),
          Text(
            _isAuthenticated
                ? 'Add items from the menu and they will be ready for a smooth checkout here.'
                : 'Browse as guest or sign in to keep your cart synced across sessions.',
            textAlign: TextAlign.center,
            style: PremiumTheme.bodyStyle(size: 12),
          ),
          const SizedBox(height: 20),
          if (!_isAuthenticated)
            SizedBox(
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: PremiumTheme.accentGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SendOTPScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    'Login for synced cart',
                    style: PremiumTheme.bodyStyle(
                      size: 14,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showClearCartDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PremiumTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Clear cart?', style: PremiumTheme.titleStyle(size: 20)),
        content: Text(
          'This removes every item from the cart.',
          style: PremiumTheme.bodyStyle(size: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: PremiumTheme.bodyStyle(
                size: 12,
                weight: FontWeight.w700,
                color: PremiumTheme.muted,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              borderRadius: BorderRadius.circular(999),
            ),
            child: ElevatedButton(
              onPressed: _clearCart,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                shadowColor: Colors.transparent,
              ),
              child: Text(
                'Clear',
                style: PremiumTheme.bodyStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartImage extends StatelessWidget {
  const _CartImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        color: PremiumTheme.surfaceRaised,
        child: const Icon(Icons.fastfood_rounded, color: PremiumTheme.accent, size: 34),
      );
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: PremiumTheme.surfaceRaised,
        child: const Icon(Icons.fastfood_rounded, color: PremiumTheme.accent, size: 34),
      ),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: PremiumTheme.surfaceRaised,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.accent),
          ),
        );
      },
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.onMinus,
    required this.onPlus,
  });

  final int quantity;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PremiumTheme.surfaceRaised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: PremiumTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(icon: Icons.remove_rounded, onTap: onMinus),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$quantity',
              style: PremiumTheme.bodyStyle(
                size: 12,
                weight: FontWeight.w700,
                color: PremiumTheme.text,
              ),
            ),
          ),
          _StepperButton(icon: Icons.add_rounded, onTap: onPlus),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        foregroundColor: PremiumTheme.accentSoft,
      ),
      icon: Icon(icon, size: 18),
    );
  }
}

class _TrustChip extends StatelessWidget {
  const _TrustChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: PremiumTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: PremiumTheme.muted),
          const SizedBox(width: 6),
          Text(
            label,
            style: PremiumTheme.bodyStyle(
              size: 11,
              weight: FontWeight.w600,
              color: PremiumTheme.text,
            ),
          ),
        ],
      ),
    );
  }
}
