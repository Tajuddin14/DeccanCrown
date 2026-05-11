import 'dart:async';
import 'dart:ui';

import 'package:auth_test/Cart/SareeCartPage.dart';
import 'package:auth_test/FireStoreServices/Firestoreservice.dart';
import 'package:auth_test/Models/delivery_models.dart';
import 'package:auth_test/Services/food_catalog_service.dart';
import 'package:auth_test/Services/location_service.dart';
import 'package:auth_test/Services/theme_controller.dart';
import 'package:auth_test/Widgets/cart_fly_overlay.dart';
import 'package:auth_test/Widgets/scroll_fade_item.dart';
import 'package:auth_test/Widgets/shimmer_text.dart';
import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/services/guest_cart_service.dart';
import 'package:auth_test/theme/premium_theme.dart';
import 'package:auth_test/Widgets/deccan_crown_loader.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

// ─── Improved Design Tokens ────────────────────────────────────────────────────
const _kRadius = 20.0;
const _kRadiusLg = 28.0;
const _kRadiusXl = 36.0;

Widget _buildRestaurantStripWidget(List<RestaurantSummary> restaurants) {
  return SizedBox(
    height: 210,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: restaurants.length,
      separatorBuilder: (_, __) => const SizedBox(width: 14),
      itemBuilder: (context, index) {
        final restaurant = restaurants[index];
        return _RestaurantCard(restaurant: restaurant);
      },
    ),
  );
}

// ─── Restaurant Card ────────────────────────────────────────────────────────────
class _RestaurantCard extends StatelessWidget {
  const _RestaurantCard({required this.restaurant});
  final RestaurantSummary restaurant;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadius),
        color: PremiumTheme.surface,
        border: Border.all(color: PremiumTheme.border),
        boxShadow: PremiumTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero image
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 88,
              width: double.infinity,
              child: restaurant.imageUrl.isNotEmpty
                  ? _FoodImage(restaurant.imageUrl)
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFFFF1E5), Color(0xFFFFD8BB)],
                        ),
                      ),
                      child: const Icon(Icons.storefront_rounded,
                          color: PremiumTheme.accent, size: 32),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            restaurant.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PremiumTheme.titleStyle(size: 14),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _MiniPill(
                icon: Icons.star_rounded,
                label: restaurant.rating.toStringAsFixed(1),
                color: const Color(0xFFF5C518),
              ),
              const SizedBox(width: 6),
              _MiniPill(
                icon: Icons.schedule_rounded,
                label: '${restaurant.prepTimeMinutes}m',
              ),
            ],
          ),
          const Spacer(),
          Text(
            restaurant.cuisines.isEmpty
                ? 'Available in your zone'
                : restaurant.cuisines.take(2).join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PremiumTheme.bodyStyle(size: 11),
          ),
        ],
      ),
    );
  }
}

// ─── Main Widget ────────────────────────────────────────────────────────────────
class SareeInterface extends StatefulWidget {
  const SareeInterface({Key? key, this.homeReloadSignal}) : super(key: key);

  final ValueListenable<int>? homeReloadSignal;

  @override
  State<SareeInterface> createState() => _SareeInterfaceState();
}

class _SareeInterfaceState extends State<SareeInterface>
    with TickerProviderStateMixin {
  static const _catalogCacheKey = 'home_catalog_cache_v1';

  final _store = FirestoreService();
  final _search = TextEditingController();
  final _topPromoController = PageController(viewportFraction: 0.92);
  final _midPromoController = PageController(viewportFraction: 0.88);
  final _scrollController = ScrollController();

  FoodCatalogResult? _catalog;
  DeliveryAvailability? _deliveryAvailability;
  List<RestaurantSummary> _zoneRestaurants = const [];
  bool _loading = true;
  double _cartTotal = 0.0;
  int _cartCount = 0;
  Map<String, int> _cartQuantities = {};
  int _topPromoIndex = 0;
  int _midPromoIndex = 0;
  String _query = '';
  String _name = 'there';
  String _location = 'Manage address';
  bool _searchFocused = false;
  bool _showLoadingOverlay = false;
  Timer? _topPromoTimer;
  Timer? _midPromoTimer;
  Timer? _catalogRefreshDebounce;
  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _catalogSubscriptions = [];
  bool _catalogWatchBootstrapped = false;

  final Map<String, Timer> _cartDebounce = {};
  final GlobalKey _cartButtonKey = GlobalKey();

  late AnimationController _heroAnimController;
  late Animation<double> _heroFadeAnim;
  late Animation<Offset> _heroSlideAnim;

  @override
  void initState() {
    super.initState();
    _heroAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _heroFadeAnim =
        CurvedAnimation(parent: _heroAnimController, curve: Curves.easeOut);
    _heroSlideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(
        parent: _heroAnimController, curve: Curves.easeOutCubic));

    widget.homeReloadSignal?.addListener(_handleHomeReload);
    _boot();
    _wirePromoTimers();
  }

  @override
  void didUpdateWidget(covariant SareeInterface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.homeReloadSignal != widget.homeReloadSignal) {
      oldWidget.homeReloadSignal?.removeListener(_handleHomeReload);
      widget.homeReloadSignal?.addListener(_handleHomeReload);
    }
  }

  @override
  void dispose() {
    widget.homeReloadSignal?.removeListener(_handleHomeReload);
    _search.dispose();
    _topPromoTimer?.cancel();
    _midPromoTimer?.cancel();
    _topPromoController.dispose();
    _midPromoController.dispose();
    _scrollController.dispose();
    _heroAnimController.dispose();
    _catalogRefreshDebounce?.cancel();
    for (final subscription in _catalogSubscriptions) {
      subscription.cancel();
    }
    _catalogSubscriptions.clear();
    for (final t in _cartDebounce.values) {
      t.cancel();
    }
    _cartDebounce.clear();
    super.dispose();
  }

  void _handleHomeReload() {
    _reloadHomeContent();
  }

  void _wirePromoTimers() {
    _topPromoTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_topPromoController.hasClients || _topBanners.length < 2) return;
      final next = (_topPromoIndex + 1) % _topBanners.length;
      _topPromoController.animateToPage(next,
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic);
    });
    _midPromoTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_midPromoController.hasClients || _middleBanners.length < 2) return;
      final next = (_midPromoIndex + 1) % _middleBanners.length;
      _midPromoController.animateToPage(next,
          duration: const Duration(milliseconds: 480),
          curve: Curves.easeOutCubic);
    });
  }

  Future<void> _boot() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedName = (prefs.getString('user_name') ?? '').trim();
    final savedAddress = (prefs.getString('user_address') ?? '').trim();
    if (cachedName.isNotEmpty) _name = cachedName;
    if (savedAddress.isNotEmpty) {
      _location = savedAddress.split(',').first.trim();
    }
    _restoreCachedCatalog(prefs);
    await Future.wait([
      _loadUserProfile(),
      _loadCatalog(),
      _loadCartCount(),
      _loadDeliveryContext(),
    ]);
    if (mounted) {
      setState(() {});
      _heroAnimController.forward();
    }
    _watchCatalogChanges();
  }

  void _restoreCachedCatalog(SharedPreferences prefs) {
    final cached = prefs.getString(_catalogCacheKey);
    if (cached == null || cached.isEmpty) return;
    final catalog = FoodCatalogResult.fromCacheJson(cached);
    if (catalog == null || !mounted) return;
    _heroAnimController.value = 1;
    setState(() {
      _catalog = catalog;
      _loading = false;
    });
  }

  Future<void> _loadUserProfile() async {
    final userId = AuthSession.currentUserDocId;
    if (userId == null || userId.isEmpty) return;
    try {
      final userData = await _store.getUserDetails(userId);
      if (!mounted || userData == null) return;
      final liveName = (userData['name'] ?? '').toString().trim();
      final liveAddress = (userData['address'] ?? '').toString().trim();
      setState(() {
        if (liveName.isNotEmpty) _name = liveName;
        if (liveAddress.isNotEmpty) {
          _location = liveAddress.split(',').first.trim();
        }
      });
    } catch (_) {}
  }

  Future<void> _loadCatalog() async {
    final prefs = await SharedPreferences.getInstance();
    final hasCatalog = _catalog != null;
    if (!hasCatalog && mounted) setState(() => _loading = true);
    try {
      final catalog = await FoodCatalogService.loadCatalog();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _loading = false;
      });
      try {
        await prefs.setString(_catalogCacheKey, catalog.toCacheJson());
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (!hasCatalog) {
        _snack('Unable to load menu from Firebase.', err: true);
      }
    }
  }

  Future<void> _reloadHomeContent() async {
    if (!mounted) {
      return;
    }
    await _runWithLoadingOverlay(() async {
      setState(() => _loading = true);
      await Future.wait([
        _loadCatalog(),
        _loadCartCount(),
        _loadDeliveryContext(),
      ]);
    });
  }

  void _watchCatalogChanges() {
    if (_catalogWatchBootstrapped) {
      return;
    }
    _catalogWatchBootstrapped = true;

    final firestore = FirebaseFirestore.instance;
    final sources = <Query<Map<String, dynamic>>>[
      firestore.collection('categories').limit(1),
      firestore.collection('items').limit(1),
      firestore.collection('appBanners').limit(1),
      firestore.collection('homeBanners').limit(1),
      firestore.collection('promotions').limit(1),
    ];

    for (final query in sources) {
      var isFirstEvent = true;
      final subscription = query.snapshots().listen((_) {
        if (isFirstEvent) {
          isFirstEvent = false;
          return;
        }
        _scheduleCatalogRefresh();
      });
      _catalogSubscriptions.add(subscription);
    }
  }

  void _scheduleCatalogRefresh() {
    _catalogRefreshDebounce?.cancel();
    _catalogRefreshDebounce = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) {
        return;
      }
      _runWithLoadingOverlay(_loadCatalog);
    });
  }

  Future<void> _runWithLoadingOverlay(Future<void> Function() action) async {
    final shouldOverlay = _catalog != null && !_loading;
    if (shouldOverlay && mounted) {
      setState(() => _showLoadingOverlay = true);
    }
    try {
      await action();
    } finally {
      if (shouldOverlay && mounted) {
        setState(() => _showLoadingOverlay = false);
      }
    }
  }

  double _parsePrice(dynamic priceRaw) {
    if (priceRaw == null) return 0.0;
    final str = priceRaw.toString().replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(str) ?? 0.0;
  }

  int _readQuantity(Map<String, dynamic> item) {
    final raw = item['quantity'];
    if (raw is num) return raw.toInt();
    return int.tryParse('${raw ?? 1}') ?? 1;
  }

  Future<void> _loadCartCount() async {
    final userId = AuthSession.currentUserDocId;
    final items = (userId == null || userId.isEmpty)
        ? await GuestCartService.getItems()
        : await _store.getCartItems(userId);
    var count = 0;
    double total = 0.0;
    final quantities = <String, int>{};
    for (final item in items) {
      final id = (item['id'] ?? '').toString();
      if (id.isEmpty || id == 'metadata' || id == 'init') continue;
      final quantity = _readQuantity(item);
      final price = _parsePrice(item['price']);
      count += quantity;
      total += quantity * price;
      quantities[id] = quantity;
    }
    if (mounted)
      setState(() {
        _cartCount = count;
        _cartQuantities = quantities;
        _cartTotal = total;
      });
  }

  Future<void> _loadDeliveryContext() async {
    final service = LocationService();
    final availability = await service.getCachedAvailability();
    final restaurants = await service.loadRestaurantsForCurrentZone();
    if (!mounted) return;
    setState(() {
      _deliveryAvailability = availability;
      _zoneRestaurants = restaurants;
    });
  }

  Future<bool> _addToCart(FoodMenuItem item, {Offset? originGlobal}) async {
    final userId = AuthSession.currentUserDocId;
    HapticFeedback.lightImpact();
    final previousQuantity = _quantityFor(item);
    _applyLocalCartQuantity(
        item.id, previousQuantity + 1, _parsePrice(item.price));

    // Fly animation
    if (originGlobal != null) {
      final cartCtx = _cartButtonKey.currentContext;
      if (cartCtx != null) {
        final cartBox = cartCtx.findRenderObject() as RenderBox?;
        if (cartBox != null) {
          final cartCenter =
              cartBox.localToGlobal(cartBox.size.center(Offset.zero));
          CartFlyOverlay.trigger(
            context: context,
            startGlobal: originGlobal,
            endGlobal: cartCenter,
          );
        }
      }
    }

    final ok = (userId == null || userId.isEmpty)
        ? await GuestCartService.addToCart(item.toCartPayload())
        : await _store.addToCart(userId, item.toCartPayload());
    if (!mounted) return ok;
    if (ok) {
      return true;
    } else {
      _applyLocalCartQuantity(
          item.id, previousQuantity, -_parsePrice(item.price));
      _snack('Failed to add ${item.title}', err: true);
      return false;
    }
  }

  Future<bool> _changeCartQuantity(FoodMenuItem item, int nextQuantity) async {
    final userId = AuthSession.currentUserDocId;
    final itemId = item.id;
    final previousQuantity = _quantityFor(item);
    final price = _parsePrice(item.price);

    final diff = nextQuantity - previousQuantity;

    // Optimistic local update
    _applyLocalCartQuantity(itemId, nextQuantity, diff * price);

    _cartDebounce[itemId]?.cancel();
    _cartDebounce[itemId] = Timer(const Duration(milliseconds: 600), () async {
      _cartDebounce.remove(itemId);
      bool ok;
      if (userId == null || userId.isEmpty) {
        ok = nextQuantity <= 0
            ? await GuestCartService.removeItem(itemId)
            : await GuestCartService.updateQuantity(itemId, nextQuantity);
      } else {
        ok = nextQuantity <= 0
            ? await _store.removeFromCart(userId, itemId)
            : await _store.updateCartItemQuantity(userId, itemId, nextQuantity);
      }
      if (!mounted) return;
      if (!ok) {
        _applyLocalCartQuantity(itemId, previousQuantity, -(diff * price));
        _snack('Unable to update ${item.title}', err: true);
      }
    });

    return true;
  }

  int _quantityFor(FoodMenuItem item) => _cartQuantities[item.id] ?? 0;

  List<FoodBanner> get _topBanners =>
      _promoDeck(_catalog?.topBanners ?? FoodBanner.fallbackTop);
  List<FoodBanner> get _middleBanners =>
      _promoDeck(_catalog?.middleBanners ?? FoodBanner.fallbackMiddle);
  List<String> get _discoverTags => _catalog?.cuisineTags ?? const [];
  FoodBanner get _heroBanner => _topBanners.first;

  void _applyLocalCartQuantity(String itemId, int quantity, double diffPrice) {
    final next = Map<String, int>.from(_cartQuantities);
    if (quantity <= 0)
      next.remove(itemId);
    else
      next[itemId] = quantity;
    final count = next.values.fold<int>(0, (sum, qty) => sum + qty);
    if (!mounted) return;
    setState(() {
      _cartQuantities = next;
      _cartCount = count;
      _cartTotal += diffPrice;
    });
  }

  List<FoodBanner> _promoDeck(List<FoodBanner> source) {
    return source;
  }

  List<FoodCategorySection> get _sections {
    final sections = _catalog?.sections ?? const <FoodCategorySection>[];
    if (_query.trim().isEmpty) return sections;
    final q = _query.toLowerCase();
    return sections
        .map((section) => FoodCategorySection(
              title: section.title,
              kicker: section.kicker,
              description: section.description,
              sourceCollection: section.sourceCollection,
              imageUrl: section.imageUrl,
              items: section.items
                  .where((item) =>
                      item.title.toLowerCase().contains(q) ||
                      item.subtitle.toLowerCase().contains(q) ||
                      item.category.toLowerCase().contains(q) ||
                      item.searchKeywords
                          .any((k) => k.toLowerCase().contains(q)))
                  .toList(),
            ))
        .where((s) =>
            s.title.toLowerCase().contains(q) ||
            s.description.toLowerCase().contains(q) ||
            s.kicker.toLowerCase().contains(q) ||
            s.items.isNotEmpty)
        .toList();
  }

  List<FoodMenuItem> _filter(List<FoodMenuItem> items) {
    if (_query.trim().isEmpty) return items;
    final q = _query.toLowerCase();
    return items
        .where((item) =>
            item.title.toLowerCase().contains(q) ||
            item.subtitle.toLowerCase().contains(q) ||
            item.category.toLowerCase().contains(q) ||
            item.searchKeywords.any((k) => k.toLowerCase().contains(q)))
        .toList();
  }

  void _applyCartSnapshot(Map<String, int>? snapshot) {
    if (snapshot == null) return;
    _loadCartCount(); // Re-fetch nicely since we don't know the exact price map easily
  }

  Future<void> _openCart() async {
    HapticFeedback.selectionClick();
    final result = await Navigator.push<Map<String, int>>(
        context,
        MaterialPageRoute(
            builder: (_) => SareeCartPage(isLoggedIn: AuthSession.isSignedIn)));
    if (result != null) {
      _applyCartSnapshot(result);
      return;
    }
    await _loadCartCount();
  }

  Future<void> _openSection(FoodCategorySection section) async {
    final result = await Navigator.push<Map<String, int>>(
        context,
        MaterialPageRoute(
            builder: (_) => CategoryCollectionPage(
                  section: section,
                  onAdd: _addToCart,
                  cartQuantities: _cartQuantities,
                  isAdding: false,
                  onIncrement: (item) =>
                      _changeCartQuantity(item, _quantityFor(item) + 1),
                  onDecrement: (item) =>
                      _changeCartQuantity(item, _quantityFor(item) - 1),
                )));
    if (result != null) {
      _applyCartSnapshot(result);
      return;
    }
    await _loadCartCount();
  }

  Future<void> _openItemDetails(FoodMenuItem item,
      {FoodCategorySection? section}) async {
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.9,
        child: FoodItemDetailsSheet(
          item: item,
          quantityResolver: () => _quantityFor(item),
          busy: false,
          onAdd: item.isAvailable ? () => _addToCart(item) : null,
          onIncrement: item.isAvailable
              ? () => _changeCartQuantity(item, _quantityFor(item) + 1)
              : null,
          onDecrement: () => _changeCartQuantity(item, _quantityFor(item) - 1),
          onViewCategory:
              section == null ? null : () => Navigator.pop(context, section),
        ),
      ),
    );
    if (result is FoodCategorySection) await _openSection(result);
  }

  void _snack(String msg, {bool err = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(
            err
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: Colors.white,
            size: 18),
        const SizedBox(width: 10),
        Expanded(
            child:
                Text(msg, style: PremiumTheme.bodyStyle(color: Colors.white))),
      ]),
      backgroundColor: err ? PremiumTheme.danger : PremiumTheme.success,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
    ));
  }

  // ──────────────────────────────────────────────────────────────────────────────
  // BUILD
  // ──────────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final rec = _filter(_catalog?.recommended ?? const []);
    final pop = _filter(_catalog?.popular ?? const []);
    final specials = _filter(_catalog?.todaysSpecials ?? const []);

    final bool hasCart = _cartCount > 0;

    return Scaffold(
      backgroundColor: PremiumTheme.bg,
      extendBodyBehindAppBar: true,
      appBar: _buildTopBar(),
      floatingActionButton: hasCart ? _buildFloatingCart() : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: SafeArea(
        bottom: false,
        child: _loading
            ? _buildLoadingState()
            : Stack(
                children: [
                  RefreshIndicator(
                    color: PremiumTheme.accent,
                    backgroundColor: PremiumTheme.surface,
                    onRefresh: () => _runWithLoadingOverlay(() async {
                      await _loadCatalog();
                      await _loadCartCount();
                      await _loadDeliveryContext();
                    }),
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // Content
                        SliverToBoxAdapter(
                          child: FadeTransition(
                            opacity: _heroFadeAnim,
                            child: SlideTransition(
                              position: _heroSlideAnim,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 22),
                                    _buildCrownMoment(),
                                    const SizedBox(height: 20),
                                    _buildPromoCarousel(
                                      controller: _topPromoController,
                                      banners: _topBanners,
                                      index: _topPromoIndex,
                                      onChanged: (i) =>
                                          setState(() => _topPromoIndex = i),
                                    ),
                                    const SizedBox(height: 20),
                                    _buildSearch(),
                                    if (_discoverTags.isNotEmpty) ...[
                                      const SizedBox(height: 14),
                                      _buildDiscoverTags(),
                                    ],
                                    if (_zoneRestaurants.isNotEmpty) ...[
                                      const SizedBox(height: 28),
                                      _buildSectionHeader('Nearby restaurants',
                                          onTap: null),
                                      const SizedBox(height: 14),
                                      _buildRestaurantStripWidget(
                                          _zoneRestaurants),
                                    ],
                                    const SizedBox(height: 28),
                                    _buildSectionHeader('Browse categories'),
                                    const SizedBox(height: 14),
                                    ScrollFadeItem(
                                      delay: Duration.zero,
                                      child: _buildCategoryGrid(),
                                    ),
                                    const SizedBox(height: 28),
                                    _buildPromoCarousel(
                                      controller: _midPromoController,
                                      banners: _middleBanners,
                                      index: _midPromoIndex,
                                      onChanged: (i) =>
                                          setState(() => _midPromoIndex = i),
                                      compact: true,
                                    ),
                                    const SizedBox(height: 28),
                                    _buildSectionHeader('Recommended for you'),
                                    const SizedBox(height: 14),
                                    ScrollFadeItem(
                                      delay: const Duration(milliseconds: 80),
                                      child: _buildRecommended(rec),
                                    ),
                                    const SizedBox(height: 28),
                                    _buildSectionHeader('Popular in Guntur'),
                                    const SizedBox(height: 14),
                                    ScrollFadeItem(
                                      delay: const Duration(milliseconds: 160),
                                      child: _buildItemList(pop),
                                    ),
                                    const SizedBox(height: 28),
                                    _buildSectionHeader(
                                        "Based on your last order"),
                                    const SizedBox(height: 14),
                                    ScrollFadeItem(
                                      delay: const Duration(milliseconds: 240),
                                      child: _buildItemList(specials),
                                    ),
                                    SizedBox(
                                        height: MediaQuery.of(context)
                                                .padding
                                                .bottom +
                                            100),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_showLoadingOverlay)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                          ),
                          child: Center(
                            child: _buildCompactRefreshLoader(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  // ── Floating Cart ─────────────────────────────────────────────────────────────
  Widget _buildFloatingCart() {
    return SlideTransition(
      position: _heroSlideAnim,
      child: GestureDetector(
        onTap: () {
          _openCart();
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            gradient: PremiumTheme.accentGradient,
            borderRadius: BorderRadius.circular(_kRadiusLg),
            boxShadow: [
              BoxShadow(
                color: PremiumTheme.accent.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shopping_bag_outlined,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$_cartCount items',
                      style: PremiumTheme.bodyStyle(
                          size: 13,
                          color: Colors.white,
                          weight: FontWeight.w700)),
                  Text('₹${_cartTotal.toStringAsFixed(0)}',
                      style: PremiumTheme.bodyStyle(
                          size: 11, color: Colors.white.withOpacity(0.8))),
                ],
              ),
              const Spacer(),
              Text('View Cart',
                  style: PremiumTheme.bodyStyle(
                      size: 14, color: Colors.white, weight: FontWeight.w800)),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white, size: 14),
            ],
          ),
        ),
      ),
    );
  }

  // ── Loading Skeleton ────────────────────────────────────────────────────────
  Widget _buildLoadingState() {
    return const DeccanCrownLoader(
        message: 'Getting the freshest items for you');
  }

  Widget _buildCompactRefreshLoader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PremiumTheme.border),
        boxShadow: PremiumTheme.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              valueColor: AlwaysStoppedAnimation<Color>(PremiumTheme.accent),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Refreshing your home feed',
            style: PremiumTheme.bodyStyle(
              size: 12,
              weight: FontWeight.w700,
              color: PremiumTheme.text,
            ),
          ),
        ],
      ),
    );
  }

// ── Top App Bar ────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildTopBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xD8F7F8FC),
              border: Border(bottom: BorderSide(color: Color(0x1AFF7A18))),
            ),
          ),
        ),
      ),
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: PremiumTheme.accentGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.navigation_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: _showLocations,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShimmerText(
                    'Deccan Crown',
                    style: PremiumTheme.titleStyle(size: 17),
                  ),
                  Text(
                    _location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PremiumTheme.bodyStyle(size: 10),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: KeyedSubtree(
            key: _cartButtonKey,
            child: _CartButton(count: _cartCount, onTap: _openCart),
          ),
        ),
      ],
    );
  }

  // ── Greeting Card ──────────────────────────────────────────────────────────────
  Widget _buildCrownMoment() {
    return _buildClassicCrownMoment();
    /*
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadiusLg),
        gradient: PremiumTheme.cardWarmGradient,
        border: Border.all(color: PremiumTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14FF7A18),
            blurRadius: 32,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_kRadiusLg),
        child: Stack(
          children: [
            Positioned.fill(
              child: _BannerMedia(
                banner: heroBanner,
                iconSize: 30,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.24),
                      Colors.black.withOpacity(0.34),
                      Colors.black.withOpacity(0.72),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 340;
                  return SizedBox(
                    height: isCompact ? 248 : 272,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.18),
                            ),
                          ),
                          child: Text(
                            heroBanner.chip,
                            style: PremiumTheme.bodyStyle(
                              size: 10,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Spacer(),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) => Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, 18 * (1 - value)),
                              child: child,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AutoSizeText(
                                heroBanner.title.trim().isNotEmpty
                                    ? heroBanner.title
                                    : 'Deccan Crown',
                                maxLines: 2,
                                minFontSize: 20,
                                style: PremiumTheme.titleStyle(
                                  size: isCompact ? 24 : 28,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              AutoSizeText(
                                heroBanner.subtitle.trim().isNotEmpty
                                    ? heroBanner.subtitle
                                    : 'Curated cravings, delivered to $_location.',
                                maxLines: 3,
                                minFontSize: 11,
                                style: PremiumTheme.bodyStyle(
                                  size: isCompact ? 11 : 12,
                                  color: Colors.white.withOpacity(0.92),
                                  weight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Divider(
                                height: 1,
                                thickness: 0.5,
                                color: Color(0x33FFFFFF),
                              ),
                              const SizedBox(height: 14),
                              _buildAddressRow(light: true),
                              if (_deliveryAvailability != null) ...[
                                const SizedBox(height: 12),
                                if (isCompact)
                                  Text(
                                    'ETA ${_deliveryAvailability!.eta} · Delivery available',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PremiumTheme.bodyStyle(
                                      size: 11,
                                      weight: FontWeight.w600,
                                      color: Colors.white.withOpacity(0.86),
                                    ),
                                  )
                                else
                                  _buildDeliveryBadge(light: true),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    */
  }

  Widget _buildClassicCrownMoment() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadiusLg),
        gradient: PremiumTheme.cardWarmGradient,
        border: Border.all(color: PremiumTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14FF7A18),
            blurRadius: 32,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Deccan Crown',
            style: PremiumTheme.titleStyle(size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            'Curated cravings, delivered to $_location.',
            style: PremiumTheme.bodyStyle(size: 13),
          ),
          const SizedBox(height: 16),
          Divider(
            color: PremiumTheme.border.withOpacity(0.6),
            height: 1,
          ),
          const SizedBox(height: 16),
          _buildAddressRow(),
          if (_deliveryAvailability != null) ...[
            const SizedBox(height: 14),
            _buildDeliveryBadge(),
          ],
        ],
      ),
    );
  }

  // ignore: unused_element
  Widget _buildBrandFeature() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadiusLg),
        gradient: LinearGradient(
          colors: ThemeController.isDark
              ? const [Color(0xFF1D2232), Color(0xFF12151E), Color(0xFF221510)]
              : const [Color(0xFFFFFFFF), Color(0xFFFFF1E5), Color(0xFFFFD8BB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: PremiumTheme.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.30),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, $_name 👋',
                        style: PremiumTheme.titleStyle(size: 22),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text('What are you craving today?',
                        style: PremiumTheme.bodyStyle(size: 12)),
                  ],
                ),
              ),
              // Greeting avatar
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: PremiumTheme.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: PremiumTheme.accent.withOpacity(0.3)),
                ),
                child: const Icon(Icons.person_outline_rounded,
                    color: PremiumTheme.accent, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
              height: 1, thickness: 0.5, color: Colors.white.withOpacity(0.07)),
          const SizedBox(height: 16),
          _buildAddressRow(),
          if (_deliveryAvailability != null) ...[
            const SizedBox(height: 14),
            _buildDeliveryBadge(),
          ],
        ],
      ),
    );
  }

  Widget _buildAddressRow({bool light = false}) {
    final labelColor =
        light ? Colors.white.withOpacity(0.82) : PremiumTheme.muted;
    final valueColor = light ? Colors.white : PremiumTheme.text;
    final iconBg =
        light ? Colors.white.withOpacity(0.16) : const Color(0x1FFF7A18);
    final iconColor = light ? Colors.white : PremiumTheme.accent;

    return GestureDetector(
      onTap: _showLocations,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.location_on_rounded,
              size: 16,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Delivering to',
                    style: PremiumTheme.bodyStyle(
                        size: 10, weight: FontWeight.w700, color: labelColor)),
                Text(_location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PremiumTheme.bodyStyle(
                        size: 13, weight: FontWeight.w700, color: valueColor)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.expand_more_rounded, color: labelColor, size: 20),
        ],
      ),
    );
  }

  Widget _buildDeliveryBadge({bool light = false}) {
    final availability = _deliveryAvailability!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Color(0x14139E5F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Color(0x3313A163)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: PremiumTheme.success,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(color: Color(0x8013A163), blurRadius: 6)
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('Delivery available · ETA ${availability.eta}',
              style: PremiumTheme.bodyStyle(
                  size: 12,
                  weight: FontWeight.w600,
                  color: PremiumTheme.success)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: PremiumTheme.success.withOpacity(0.15),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text('Open',
                style: PremiumTheme.bodyStyle(
                    size: 10,
                    weight: FontWeight.w800,
                    color: PremiumTheme.success)),
          ),
        ],
      ),
    );
  }

  // ── Search ─────────────────────────────────────────────────────────────────────
  Widget _buildSearch() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadius),
        color: PremiumTheme.surface,
        border: Border.all(
          color: _searchFocused ? PremiumTheme.accent : PremiumTheme.border,
          width: _searchFocused ? 1.5 : 1,
        ),
        boxShadow: _searchFocused
            ? PremiumTheme.searchFocusShadow
            : PremiumTheme.cardShadow,
      ),
      child: TextField(
        controller: _search,
        onChanged: (v) => setState(() => _query = v),
        onTap: () => setState(() => _searchFocused = true),
        onTapOutside: (_) => setState(() => _searchFocused = false),
        style: PremiumTheme.bodyStyle(color: PremiumTheme.text, size: 14),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Search for food, drinks…',
          hintStyle:
              PremiumTheme.bodyStyle(color: PremiumTheme.muted, size: 14),
          prefixIcon: const Icon(Icons.search_rounded,
              color: PremiumTheme.accent, size: 20),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_query.isNotEmpty)
                IconButton(
                  onPressed: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                  icon: const Icon(Icons.close_rounded,
                      color: PremiumTheme.muted, size: 18),
                ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.mic_none_rounded,
                    color: PremiumTheme.accent, size: 20),
              ),
            ],
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  // ── Discover Tags ──────────────────────────────────────────────────────────────
  Widget _buildDiscoverTags() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _discoverTags.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final tag = _discoverTags[index];
          final selected = _query.trim().toLowerCase() == tag.toLowerCase();
          return GestureDetector(
            onTap: () {
              _search.text = tag;
              setState(() => _query = tag);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: selected ? PremiumTheme.accentGradient : null,
                color: selected ? null : PremiumTheme.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected ? Colors.transparent : PremiumTheme.border,
                ),
              ),
              child: Text(tag,
                  style: PremiumTheme.bodyStyle(
                      size: 12,
                      weight: FontWeight.w700,
                      color: selected ? Colors.white : PremiumTheme.text)),
            ),
          );
        },
      ),
    );
  }

  // ── Section Header ─────────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String title, {VoidCallback? onTap}) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            gradient: PremiumTheme.accentGradient,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: PremiumTheme.titleStyle(size: 17))),
        if (onTap != null)
          GestureDetector(
            onTap: onTap,
            child: Text('See all',
                style: PremiumTheme.bodyStyle(
                    size: 12,
                    weight: FontWeight.w700,
                    color: PremiumTheme.accent)),
          ),
      ],
    );
  }

  // ── Hero Banner ────────────────────────────────────────────────────────────────
  Widget _buildHero(FoodMenuItem? lead) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadiusXl),
        gradient: PremiumTheme.heroBgGradient,
        border: Border.all(color: PremiumTheme.border),
        boxShadow: PremiumTheme.heroShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: lead?.offerTag.isNotEmpty == true
                  ? PremiumTheme.accentGradient
                  : null,
              color: lead?.offerTag.isNotEmpty == true
                  ? null
                  : const Color(0x14FF7A18),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              lead?.offerTag.isNotEmpty == true
                  ? lead!.offerTag
                  : '✦ Premium everyday dining',
              style: PremiumTheme.bodyStyle(
                  size: 11,
                  weight: FontWeight.w700,
                  color: lead?.offerTag.isNotEmpty == true
                      ? Colors.white
                      : PremiumTheme.accent),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            lead == null
                ? 'Beautiful food,\nhot and fresh,\ndelivered fast.'
                : 'Fresh ${lead.category.toLowerCase()}\nstart here today.',
            style: PremiumTheme.titleStyle(size: 30),
          ),
          const SizedBox(height: 10),
          Text(
            lead == null
                ? 'Live categories, daily specials, and smooth ordering — all in one place.'
                : '${lead.title} · rated ${lead.rating.toStringAsFixed(1)} · ${lead.prepLabel} away.',
            style: PremiumTheme.bodyStyle(size: 13),
          ),
          const SizedBox(height: 20),
          if (lead != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoPill(
                    icon: lead.isVeg
                        ? Icons.eco_outlined
                        : Icons.restaurant_menu_outlined,
                    label: lead.isVeg ? 'Veg' : 'Non veg'),
                _InfoPill(
                    icon: Icons.star_rounded,
                    label: lead.rating.toStringAsFixed(1)),
                _InfoPill(icon: Icons.schedule_rounded, label: lead.prepLabel),
              ],
            ),
            const SizedBox(height: 20),
          ],
          Row(
            children: [
              _HeroAction(
                label: 'Explore menu',
                icon: Icons.arrow_forward_rounded,
                filled: true,
                onTap: () {
                  final sections = _sections;
                  if (sections.isNotEmpty) _openSection(sections.first);
                },
              ),
              const SizedBox(width: 10),
              _HeroAction(
                label: 'Cart',
                icon: Icons.shopping_bag_outlined,
                filled: false,
                onTap: _openCart,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Promo Carousel ─────────────────────────────────────────────────────────────
  Widget _buildPromoCarousel({
    required PageController controller,
    required List<FoodBanner> banners,
    required int index,
    required ValueChanged<int> onChanged,
    bool compact = false,
  }) {
    final height = compact ? 220.0 : 236.0;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: PageView.builder(
            controller: controller,
            onPageChanged: onChanged,
            itemCount: banners.length,
            itemBuilder: (context, i) {
              final banner = banners[i];
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_kRadiusLg),
                    border: Border.all(color: PremiumTheme.border),
                    boxShadow: PremiumTheme.heroShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_kRadiusLg),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _BannerMedia(
                          banner: banner,
                          iconSize: compact ? 24 : 28,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.28),
                                Colors.black.withOpacity(0.14),
                                Colors.black.withOpacity(0.55),
                              ],
                              stops: const [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            18,
                            compact ? 16 : 18,
                            18,
                            compact ? 14 : 18,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.26),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.18),
                                  ),
                                ),
                                child: Text(
                                  banner.chip,
                                  style: PremiumTheme.bodyStyle(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _AdaptiveBannerText(
                                banner.title,
                                maxLines: compact ? 2 : 3,
                                maxFontSize: compact ? 20 : 26,
                                minFontSize: compact ? 15 : 18,
                                style: PremiumTheme.titleStyle(
                                  size: compact ? 20 : 26,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _AdaptiveBannerText(
                                banner.subtitle,
                                maxLines: compact ? 1 : 3,
                                maxFontSize: compact ? 11 : 14,
                                minFontSize: compact ? 9 : 10,
                                style: PremiumTheme.bodyStyle(
                                  size: compact ? 11 : 14,
                                  color: Colors.white.withOpacity(0.95),
                                  weight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: compact ? 4 : 18),
                              if (!compact && banner.ctaLabel.trim().isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.16),
                                    ),
                                  ),
                                  child: Text(
                                    banner.ctaLabel,
                                    style: PremiumTheme.bodyStyle(
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
              banners.length,
              (dot) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: index == dot ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      gradient:
                          index == dot ? PremiumTheme.accentGradient : null,
                      color: index == dot ? null : PremiumTheme.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  )),
        ),
      ],
    );
  }

  // ── Category Grid ──────────────────────────────────────────────────────────────
  Widget _buildCategoryGrid() {
    if (_sections.isEmpty && _query.trim().isNotEmpty) {
      return _buildSearchEmptyState();
    }
    if (_sections.isEmpty) {
      return _empty('No categories yet',
          'Add menu documents in Firebase to see them here.');
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final w = (constraints.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: _sections
              .map((section) => SizedBox(
                    width: w,
                    child: _TapScale(
                      onTap: () => _openSection(section),
                      child: Container(
                        height: 175,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(_kRadius),
                          border: Border.all(
                              color: PremiumTheme.accent.withOpacity(0.15)),
                          boxShadow: [
                            BoxShadow(
                              color: PremiumTheme.accent.withOpacity(0.12),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(_kRadius),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                  child: _FoodImage(section.heroImage)),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        const Color(0xFF1A0D05)
                                            .withOpacity(.25),
                                        const Color(0xFF1A0D05)
                                            .withOpacity(.88),
                                      ],
                                      stops: const [0.15, 0.55, 1.0],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(.15),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text('${section.itemCount} items',
                                          style: PremiumTheme.bodyStyle(
                                              size: 10,
                                              weight: FontWeight.w700,
                                              color: Colors.white)),
                                    ),
                                    const Spacer(),
                                    Text(section.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: PremiumTheme.titleStyle(
                                          size: 16,
                                          color: Colors.white,
                                        ).copyWith(
                                          shadows: const [
                                            Shadow(
                                              color: Colors.black54,
                                              blurRadius: 8,
                                              offset: Offset(0, 2),
                                            )
                                          ],
                                        )),
                                    const SizedBox(height: 4),
                                    Text(section.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: PremiumTheme.bodyStyle(
                                                size: 11, color: Colors.white)
                                            .copyWith(
                                          shadows: const [
                                            Shadow(
                                              color: Colors.black45,
                                              blurRadius: 6,
                                            ),
                                          ],
                                        )),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ))
              .toList(),
        );
      },
    );
  }

  // ── Recommended ────────────────────────────────────────────────────────────────
  Widget _buildSearchEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadius),
        color: PremiumTheme.surface,
        border: Border.all(color: PremiumTheme.border),
        boxShadow: PremiumTheme.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0x14FF7A18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.search_off_rounded,
                color: PremiumTheme.accent, size: 32),
          ),
          const SizedBox(height: 16),
          Text('No results for "$_query"',
              style: PremiumTheme.titleStyle(size: 16)),
          const SizedBox(height: 8),
          Text('Try searching for biryani, desserts, or drinks',
              textAlign: TextAlign.center,
              style: PremiumTheme.bodyStyle(size: 12)),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () {
              _search.clear();
              setState(() => _query = '');
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                gradient: PremiumTheme.accentGradient,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('Clear search',
                  style: PremiumTheme.bodyStyle(
                      size: 13, weight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommended(List<FoodMenuItem> items) {
    if (items.isEmpty) {
      return _empty('No recommendations yet',
          'Recommendations will appear once collections have data.');
    }
    return SizedBox(
      height: 348,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final item = items[index];
          return SizedBox(
            width: 255,
            child: _TapScale(
              onTap: () => _openItemDetails(item),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_kRadiusLg),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFFFF9F4),
                      Color(0xFFFFF3E8),
                    ],
                  ),
                  border:
                      Border.all(color: PremiumTheme.accent.withOpacity(0.12)),
                  boxShadow: [
                    BoxShadow(
                        color: PremiumTheme.accent.withOpacity(0.10),
                        blurRadius: 24,
                        offset: const Offset(0, 10)),
                    BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(_kRadiusLg)),
                      child: SizedBox(
                        height: 135,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _FoodImage(item.imageUrl),
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withOpacity(.78)
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 12,
                              top: 12,
                              right: 12,
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 5),
                                      decoration: BoxDecoration(
                                        gradient: PremiumTheme.accentGradient,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        item.tag,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: PremiumTheme.bodyStyle(
                                            size: 9,
                                            weight: FontWeight.w700,
                                            color: Colors.white),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.4),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          item.category,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.right,
                                          style: PremiumTheme.bodyStyle(
                                              size: 9,
                                              weight: FontWeight.w700,
                                              color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 10,
                              child: Text(item.price,
                                  style: PremiumTheme.titleStyle(
                                    size: 16,
                                    color: Colors.white,
                                    weight: FontWeight.w800,
                                  )),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PremiumTheme.titleStyle(
                                  size: 15,
                                  color: const Color(0xFF2D1810),
                                )),
                            const SizedBox(height: 5),
                            Text(item.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: PremiumTheme.bodyStyle(
                                    size: 11, color: const Color(0xFF8B6B58))),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _InfoPill(
                                    icon: Icons.schedule_rounded,
                                    label: item.prepLabel),
                                if (!item.isAvailable)
                                  const _InfoPill(
                                      icon: Icons.block_rounded,
                                      label: 'Unavailable',
                                      color: PremiumTheme.danger),
                              ],
                            ),
                            const Spacer(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _TinyAction(
                                  label: 'View menu',
                                  onTap: () {
                                    FoodCategorySection? section;
                                    for (final entry in _sections) {
                                      if (entry.title == item.category) {
                                        section = entry;
                                        break;
                                      }
                                    }
                                    if (section != null) _openSection(section);
                                  },
                                ),
                                _CartAction(
                                  quantity: _quantityFor(item),
                                  onAdd: () => item.isAvailable
                                      ? _addToCart(item)
                                      : null,
                                  onIncrement: () => item.isAvailable
                                      ? _changeCartQuantity(
                                          item, _quantityFor(item) + 1)
                                      : null,
                                  onDecrement: () => _changeCartQuantity(
                                      item, _quantityFor(item) - 1),
                                  filled: false,
                                  labelWhenUnavailable: 'Unavailable',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Item List ──────────────────────────────────────────────────────────────────
  Widget _buildItemList(List<FoodMenuItem> items) {
    if (items.isEmpty) {
      return _empty('No items available',
          'Add menu items in Firebase and they\'ll appear automatically.');
    }
    return Column(
      children: items
          .map((item) => _TapScale(
                onTap: () => _openItemDetails(item),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_kRadius),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFFFFAF6),
                      ],
                    ),
                    border: Border.all(
                        color: PremiumTheme.accent.withOpacity(0.10)),
                    boxShadow: [
                      BoxShadow(
                          color: PremiumTheme.accent.withOpacity(0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 8)),
                      BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                            width: 90,
                            height: 90,
                            child: _FoodImage(item.imageUrl)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                // Veg/Non-veg indicator
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: item.isVeg
                                            ? PremiumTheme.success
                                            : PremiumTheme.danger),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: item.isVeg
                                            ? PremiumTheme.success
                                            : PremiumTheme.danger,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: PremiumTheme.titleStyle(
                                        size: 14,
                                        color: const Color(0xFF2D1810),
                                      )),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(item.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: PremiumTheme.bodyStyle(size: 11)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                _MiniPill(
                                    icon: Icons.star_rounded,
                                    label: item.rating.toStringAsFixed(1),
                                    color: const Color(0xFFF5C518)),
                                const SizedBox(width: 6),
                                _MiniPill(
                                    icon: Icons.schedule_rounded,
                                    label: item.prepLabel),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(item.price,
                                    style: PremiumTheme.titleStyle(
                                        size: 16,
                                        weight: FontWeight.w800,
                                        color: PremiumTheme.accent)),
                                const Spacer(),
                                _CartAction(
                                  quantity: _quantityFor(item),
                                  onAdd: () => item.isAvailable
                                      ? _addToCart(item)
                                      : null,
                                  onIncrement: () => item.isAvailable
                                      ? _changeCartQuantity(
                                          item, _quantityFor(item) + 1)
                                      : null,
                                  onDecrement: () => _changeCartQuantity(
                                      item, _quantityFor(item) - 1),
                                  labelWhenUnavailable: 'Unavailable',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  // ── Empty State ────────────────────────────────────────────────────────────────
  Widget _empty(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kRadius),
        color: PremiumTheme.surface,
        border: Border.all(color: PremiumTheme.border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0x1AFF7A18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.inventory_2_outlined,
                color: PremiumTheme.accent, size: 26),
          ),
          const SizedBox(height: 12),
          Text(title, style: PremiumTheme.titleStyle(size: 15)),
          const SizedBox(height: 6),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: PremiumTheme.bodyStyle(size: 12)),
        ],
      ),
    );
  }

  // ── Location Bottom Sheet ──────────────────────────────────────────────────────
  void _showLocations() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: PremiumTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(_kRadiusLg))),
      builder: (context) => SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: 0.68,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: PremiumTheme.border,
                        borderRadius: BorderRadius.circular(999)),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Choose delivery area',
                    style: PremiumTheme.titleStyle(size: 20)),
                const SizedBox(height: 4),
                Text('Available service areas in Guntur',
                    style: PremiumTheme.bodyStyle(size: 12)),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: [
                      ...[
                        'Arundelpet',
                        'Brodipet',
                        'Lakshmipuram',
                        'Patnam Bazar',
                        'Kothapet',
                        'Nallapadu',
                        'Sitaram Nagar',
                        'Sangadigunta',
                        'Brindavan Gardens',
                        'Vidyanagar',
                      ].map((location) {
                        final selected = _location == location;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: selected
                                ? PremiumTheme.accent.withOpacity(0.10)
                                : Colors.transparent,
                            border: Border.all(
                              color: selected
                                  ? PremiumTheme.accent.withOpacity(0.3)
                                  : Colors.transparent,
                            ),
                          ),
                          child: ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            leading: Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: selected
                                  ? PremiumTheme.accent
                                  : PremiumTheme.muted,
                              size: 20,
                            ),
                            title: Text(location,
                                style: PremiumTheme.bodyStyle(
                                    color: PremiumTheme.text,
                                    weight: FontWeight.w600)),
                            trailing: selected
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      gradient: PremiumTheme.accentGradient,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text('Selected',
                                        style: PremiumTheme.bodyStyle(
                                            size: 10,
                                            weight: FontWeight.w700,
                                            color: Colors.white)),
                                  )
                                : null,
                            onTap: () {
                              setState(() => _location = location);
                              HapticFeedback.selectionClick();
                              Navigator.pop(context);
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Mini Pill ─────────────────────────────────────────────────────────────────
class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? PremiumTheme.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: c),
        const SizedBox(width: 3),
        Text(label,
            style: PremiumTheme.bodyStyle(
                size: 11, weight: FontWeight.w700, color: c)),
      ],
    );
  }
}

class _BannerMedia extends StatefulWidget {
  const _BannerMedia({
    required this.banner,
    required this.iconSize,
  });

  final FoodBanner banner;
  final double iconSize;

  @override
  State<_BannerMedia> createState() => _BannerMediaState();
}

class _BannerMediaState extends State<_BannerMedia> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _prepareVideo();
  }

  @override
  void didUpdateWidget(covariant _BannerMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banner.videoUrl != widget.banner.videoUrl) {
      _disposeVideo();
      _prepareVideo();
    }
  }

  Future<void> _prepareVideo() async {
    final videoUrl = widget.banner.videoUrl.trim();
    if (videoUrl.isEmpty) return;
    final uri = Uri.tryParse(videoUrl);
    if (uri == null || !uri.hasScheme) return;

    final controller = VideoPlayerController.networkUrl(uri);
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) {
        await _abandonController(controller);
        return;
      }
      await controller.setLooping(true);
      if (!mounted || _controller != controller) {
        await _abandonController(controller);
        return;
      }
      await controller.setVolume(0);
      if (!mounted || _controller != controller) {
        await _abandonController(controller);
        return;
      }
      await controller.play();
      if (!mounted || _controller != controller) {
        await _abandonController(controller);
        return;
      }
      setState(() {});
    } catch (_) {
      _disposeVideo();
    }
  }

  Future<void> _abandonController(VideoPlayerController controller) async {
    if (_controller == controller) {
      _controller = null;
      await controller.dispose();
    }
  }

  void _disposeVideo() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: VideoPlayer(controller),
        ),
      );
    }

    if (widget.banner.imageUrl.isNotEmpty) {
      return Image.network(
        widget.banner.imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        alignment: Alignment.center,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _fallback(showLoader: true);
        },
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    return _fallback();
  }

  Widget _fallback({bool showLoader = false}) {
    return ColoredBox(
      color: const Color(0xFF2A2F3A),
      child: Center(
        child: showLoader
            ? const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Icon(
                Icons.campaign_outlined,
                color: Colors.white,
                size: widget.iconSize,
              ),
      ),
    );
  }
}

class _AdaptiveBannerText extends StatelessWidget {
  const _AdaptiveBannerText(
    this.text, {
    required this.style,
    required this.maxLines,
    required this.maxFontSize,
    required this.minFontSize,
  });

  final String text;
  final TextStyle style;
  final int maxLines;
  final double maxFontSize;
  final double minFontSize;

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final direction = Directionality.of(context);
        var resolvedSize = maxFontSize;

        while (resolvedSize > minFontSize) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: style.copyWith(fontSize: resolvedSize),
            ),
            textDirection: direction,
            maxLines: maxLines,
          )..layout(maxWidth: constraints.maxWidth);

          if (!painter.didExceedMaxLines) {
            break;
          }
          resolvedSize -= 1;
        }

        return Text(
          text,
          maxLines: maxLines,
          softWrap: true,
          overflow: TextOverflow.fade,
          style: style.copyWith(
            fontSize: resolvedSize.clamp(minFontSize, maxFontSize),
          ),
        );
      },
    );
  }
}

// ─── CategoryCollectionPage ───────────────────────────────────────────────────
class CategoryCollectionPage extends StatefulWidget {
  const CategoryCollectionPage({
    Key? key,
    required this.section,
    required this.onAdd,
    required this.cartQuantities,
    required this.onIncrement,
    required this.onDecrement,
    required this.isAdding,
  }) : super(key: key);

  final FoodCategorySection section;
  final Future<bool> Function(FoodMenuItem item) onAdd;
  final Map<String, int> cartQuantities;
  final Future<bool> Function(FoodMenuItem item) onIncrement;
  final Future<bool> Function(FoodMenuItem item) onDecrement;
  final bool isAdding;

  @override
  State<CategoryCollectionPage> createState() => _CategoryCollectionPageState();
}

class _CategoryCollectionPageState extends State<CategoryCollectionPage> {
  late Map<String, int> _localQuantities;

  @override
  void initState() {
    super.initState();
    _localQuantities = Map<String, int>.from(widget.cartQuantities);
  }

  @override
  void didUpdateWidget(covariant CategoryCollectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cartQuantities != widget.cartQuantities) {
      _localQuantities = Map<String, int>.from(widget.cartQuantities);
    }
  }

  Map<String, int> _cartSnapshot() {
    final snapshot = <String, int>{};
    for (final entry in _localQuantities.entries) {
      if (entry.key.trim().isEmpty || entry.value <= 0) continue;
      snapshot[entry.key] = entry.value;
    }
    return snapshot;
  }

  void _showItemDetails(FoodMenuItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.9,
        child: FoodItemDetailsSheet(
          item: item,
          quantityResolver: () => _localQuantities[item.id] ?? 0,
          busy: widget.isAdding,
          onAdd: item.isAvailable ? () => _handleAdd(item) : null,
          onIncrement: item.isAvailable ? () => _handleIncrement(item) : null,
          onDecrement: () => _handleDecrement(item),
        ),
      ),
    );
  }

  Future<void> _handleAdd(FoodMenuItem item) async {
    final ok = await widget.onAdd(item);
    if (!ok || !mounted) return;
    setState(
        () => _localQuantities[item.id] = (_localQuantities[item.id] ?? 0) + 1);
  }

  Future<void> _handleIncrement(FoodMenuItem item) async {
    final ok = await widget.onIncrement(item);
    if (!ok || !mounted) return;
    setState(
        () => _localQuantities[item.id] = (_localQuantities[item.id] ?? 0) + 1);
  }

  Future<void> _handleDecrement(FoodMenuItem item) async {
    final ok = await widget.onDecrement(item);
    if (!ok || !mounted) return;
    setState(() {
      final next = (_localQuantities[item.id] ?? 0) - 1;
      if (next <= 0)
        _localQuantities.remove(item.id);
      else
        _localQuantities[item.id] = next;
    });
  }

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
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Section hero header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () =>
                                Navigator.pop(context, _cartSnapshot()),
                            style: IconButton.styleFrom(
                              backgroundColor: PremiumTheme.surface,
                              foregroundColor: PremiumTheme.text,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            icon:
                                const Icon(Icons.arrow_back_rounded, size: 20),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: PremiumTheme.accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: PremiumTheme.accent.withOpacity(0.3)),
                            ),
                            child: Text('${widget.section.itemCount} items',
                                style: PremiumTheme.bodyStyle(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: PremiumTheme.accent)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: SizedBox(
                          height: 200,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _FoodImage(widget.section.heroImage),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withOpacity(.08),
                                        Colors.black.withOpacity(.82)
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Spacer(),
                                    Text(widget.section.title,
                                        style: PremiumTheme.titleStyle(
                                          size: 26,
                                          color: Colors.white,
                                        ).copyWith(
                                          shadows: const [
                                            Shadow(
                                              color: Colors.black54,
                                              blurRadius: 12,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        )),
                                    const SizedBox(height: 6),
                                    Text(widget.section.description,
                                        style: PremiumTheme.bodyStyle(
                                                size: 13, color: Colors.white70)
                                            .copyWith(
                                          shadows: const [
                                            Shadow(
                                              color: Colors.black38,
                                              blurRadius: 8,
                                            ),
                                          ],
                                        )),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              // Items list
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (widget.section.items.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: PremiumTheme.surface,
                          ),
                          child: Text(
                            'No documents found in ${widget.section.sourceCollection} yet.',
                            style: PremiumTheme.bodyStyle(size: 13),
                          ),
                        );
                      }
                      final item = widget.section.items[index];
                      return _TapScale(
                        onTap: () => _showItemDetails(item),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFFFFFF),
                                Color(0xFFFFFAF6),
                              ],
                            ),
                            border: Border.all(
                                color: PremiumTheme.accent.withOpacity(0.10)),
                            boxShadow: [
                              BoxShadow(
                                color: PremiumTheme.accent.withOpacity(0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                    width: 84,
                                    height: 84,
                                    child: _FoodImage(item.imageUrl)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.title,
                                        style: PremiumTheme.titleStyle(
                                          size: 14,
                                          color: const Color(0xFF2D1810),
                                        )),
                                    const SizedBox(height: 5),
                                    Text(item.subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: PremiumTheme.bodyStyle(
                                          size: 11,
                                          color: const Color(0xFF8B6B58),
                                        )),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Text(item.price,
                                            style: PremiumTheme.titleStyle(
                                                size: 16,
                                                weight: FontWeight.w800,
                                                color: PremiumTheme.accent)),
                                        const Spacer(),
                                        _CartAction(
                                          quantity:
                                              _localQuantities[item.id] ?? 0,
                                          busy: widget.isAdding,
                                          onAdd: () => _handleAdd(item),
                                          onIncrement: () =>
                                              _handleIncrement(item),
                                          onDecrement: () =>
                                              _handleDecrement(item),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: widget.section.items.isEmpty
                        ? 1
                        : widget.section.items.length,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── FoodItemDetailsSheet ─────────────────────────────────────────────────────
class FoodItemDetailsSheet extends StatefulWidget {
  const FoodItemDetailsSheet({
    Key? key,
    required this.item,
    required this.quantityResolver,
    required this.busy,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
    this.onViewCategory,
  }) : super(key: key);

  final FoodMenuItem item;
  final int Function() quantityResolver;
  final bool busy;
  final Future<void> Function()? onAdd;
  final Future<void> Function()? onIncrement;
  final Future<void> Function()? onDecrement;
  final VoidCallback? onViewCategory;

  @override
  State<FoodItemDetailsSheet> createState() => _FoodItemDetailsSheetState();
}

class _FoodItemDetailsSheetState extends State<FoodItemDetailsSheet> {
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.quantityResolver();
  }

  Future<void> _runAction(Future<void> Function()? action) async {
    if (action == null) return;
    await action();
    if (!mounted) return;
    setState(() => _quantity = widget.quantityResolver());
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Container(
      decoration: BoxDecoration(
        color: PremiumTheme.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: PremiumTheme.border,
                borderRadius: BorderRadius.circular(999)),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                // Hero image with overlaid info
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: AspectRatio(
                    aspectRatio: 1.2,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _FoodImage(item.imageUrl),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.6)
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: Row(
                            children: [
                              // Veg/Non-veg
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: (item.isVeg
                                          ? PremiumTheme.success
                                          : PremiumTheme.danger)
                                      .withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: item.isVeg
                                        ? PremiumTheme.success
                                        : PremiumTheme.danger,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      item.isVeg
                                          ? Icons.eco_rounded
                                          : Icons.restaurant_menu_rounded,
                                      color: item.isVeg
                                          ? PremiumTheme.success
                                          : PremiumTheme.danger,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(item.isVeg ? 'Veg' : 'Non veg',
                                        style: PremiumTheme.bodyStyle(
                                            size: 10,
                                            weight: FontWeight.w700,
                                            color: item.isVeg
                                                ? PremiumTheme.success
                                                : PremiumTheme.danger)),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  gradient: PremiumTheme.accentGradient,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(item.tag,
                                    style: PremiumTheme.bodyStyle(
                                        size: 10,
                                        weight: FontWeight.w700,
                                        color: Colors.white)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // Pills row
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoPill(
                        icon: Icons.schedule_rounded, label: item.prepLabel),
                    _InfoPill(
                        icon: Icons.local_offer_outlined, label: item.category),
                  ],
                ),
                const SizedBox(height: 16),
                Text(item.title, style: PremiumTheme.titleStyle(size: 24)),
                const SizedBox(height: 8),
                Text(
                  item.subtitle.isEmpty
                      ? 'Freshly prepared and delivered with care.'
                      : item.subtitle,
                  style: PremiumTheme.bodyStyle(size: 13),
                ),
                const SizedBox(height: 20),
                // Price + Cart card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: PremiumTheme.surface,
                    border:
                        Border.all(color: PremiumTheme.border.withOpacity(0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(item.price,
                              style: PremiumTheme.titleStyle(
                                  size: 22, color: PremiumTheme.accentSoft)),
                          const Spacer(),
                          if (!item.isAvailable)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: PremiumTheme.danger.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                    color:
                                        PremiumTheme.danger.withOpacity(0.3)),
                              ),
                              child: Text('Unavailable',
                                  style: PremiumTheme.bodyStyle(
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: PremiumTheme.danger)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _CartAction(
                        quantity: _quantity,
                        busy: widget.busy,
                        onAdd: item.isAvailable
                            ? () => _runAction(widget.onAdd)
                            : null,
                        onIncrement: item.isAvailable
                            ? () => _runAction(widget.onIncrement)
                            : null,
                        onDecrement: () => _runAction(widget.onDecrement),
                        labelWhenUnavailable: 'Unavailable',
                      ),
                      if (widget.onViewCategory != null) ...[
                        const SizedBox(height: 12),
                        _TinyAction(
                            label: 'Browse category',
                            onTap: widget.onViewCategory,
                            filled: false),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        decoration: BoxDecoration(
          gradient: filled ? PremiumTheme.accentGradient : null,
          color: filled ? null : Colors.white.withOpacity(.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color:
                  filled ? Colors.transparent : Colors.white.withOpacity(.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: PremiumTheme.bodyStyle(
                    size: 13, weight: FontWeight.w700, color: Colors.white)),
            const SizedBox(width: 8),
            Icon(icon, size: 15, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _TinyAction extends StatelessWidget {
  const _TinyAction(
      {required this.label, required this.onTap, this.filled = true});
  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: filled ? PremiumTheme.accentGradient : null,
          color: filled ? null : PremiumTheme.surfaceRaised,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: filled ? Colors.transparent : PremiumTheme.border),
        ),
        child: Text(label,
            style: PremiumTheme.bodyStyle(
                size: 11, weight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: PremiumTheme.bgSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: PremiumTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color ?? PremiumTheme.muted),
          const SizedBox(width: 5),
          Text(label,
              style: PremiumTheme.bodyStyle(
                  size: 10,
                  weight: FontWeight.w700,
                  color: color == null ? PremiumTheme.text : color)),
        ],
      ),
    );
  }
}

class _CartAction extends StatelessWidget {
  const _CartAction({
    required this.quantity,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
    this.filled = false,
    this.labelWhenUnavailable = 'Unavailable',
    this.busy = false,
  });

  final int quantity;
  final VoidCallback? onAdd;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;
  final bool filled;
  final String labelWhenUnavailable;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    if (onAdd == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: PremiumTheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: PremiumTheme.border),
        ),
        child: Text(labelWhenUnavailable,
            style:
                PremiumTheme.bodyStyle(size: 12, color: PremiumTheme.danger)),
      );
    }

    return quantity > 0
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: PremiumTheme.accent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x33FF7A18),
                    blurRadius: 8,
                    offset: Offset(0, 4)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: onDecrement,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: Colors.white24, shape: BoxShape.circle),
                    child: const Icon(Icons.remove_rounded,
                        color: Colors.white, size: 14),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('$quantity',
                      style: PremiumTheme.bodyStyle(
                          size: 13,
                          color: Colors.white,
                          weight: FontWeight.w700)),
                ),
                GestureDetector(
                  onTap: onIncrement,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        color: Colors.white24, shape: BoxShape.circle),
                    child: const Icon(Icons.add_rounded,
                        color: Colors.white, size: 14),
                  ),
                ),
              ],
            ),
          )
        : GestureDetector(
            onTap: onAdd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: filled ? PremiumTheme.accent : const Color(0x1FFF7A18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('ADD',
                  style: PremiumTheme.bodyStyle(
                    size: 13,
                    weight: FontWeight.w800,
                    color: filled ? Colors.white : PremiumTheme.accent,
                  )),
            ),
          );
  }
}

class _CartQtyButton extends StatelessWidget {
  const _CartQtyButton(
      {required this.icon, required this.onTap, required this.light});
  final IconData icon;
  final VoidCallback? onTap;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Icon(icon,
            size: 15, color: light ? Colors.white : PremiumTheme.accentSoft),
      ),
    );
  }
}

class _CartButton extends StatelessWidget {
  const _CartButton({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: PremiumTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: PremiumTheme.border),
            ),
            child: Icon(Icons.shopping_cart_outlined,
                color: PremiumTheme.text, size: 20),
          ),
        ),
        if (count > 0)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                gradient: PremiumTheme.accentGradient,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$count',
                  style: PremiumTheme.bodyStyle(
                      size: 10, weight: FontWeight.w800, color: Colors.white)),
            ),
          ),
      ],
    );
  }
}

class _TapScale extends StatefulWidget {
  const _TapScale({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  State<_TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<_TapScale> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapDown: (_) => setState(() => _scale = .97),
      onTapUp: (_) => setState(() => _scale = 1),
      onTapCancel: () => setState(() => _scale = 1),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _FoodImage extends StatelessWidget {
  const _FoodImage(this.url);
  final String url;

  @override
  Widget build(BuildContext context) {
    return url.isNotEmpty
        ? Image.network(
            url,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return _placeholder();
            },
            errorBuilder: (_, __, ___) => _placeholder(),
          )
        : _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: PremiumTheme.bgSoft,
      child: const Center(
        child:
            Icon(Icons.fastfood_rounded, color: PremiumTheme.accent, size: 30),
      ),
    );
  }
}

/// Animated shimmer skeleton box for loading states.
class _ShimmerBox extends StatefulWidget {
  const _ShimmerBox({required this.height, required this.radius});
  final double height;
  final double radius;

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              PremiumTheme.shimmerBase,
              Color.lerp(PremiumTheme.shimmerBase,
                  PremiumTheme.shimmerHighlight, _anim.value)!,
              PremiumTheme.shimmerBase,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }
}

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget child;

  _StickyHeaderDelegate(
      {required this.minHeight, required this.maxHeight, required this.child});

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_StickyHeaderDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        child != oldDelegate.child;
  }
}

class ShimmerSkeletonUI extends StatelessWidget {
  const ShimmerSkeletonUI({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _box(80, double.infinity, 20),
      const SizedBox(height: 20),
      _box(185, double.infinity, 20),
      const SizedBox(height: 28),
      Row(
        children: [
          _box(32, 100, 16),
          const SizedBox(width: 10),
          _box(32, 100, 16),
          const SizedBox(width: 10),
          _box(32, 100, 16),
        ],
      ),
      const SizedBox(height: 28),
      _box(20, 150, 4),
      const SizedBox(height: 14),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.8,
        children: List.generate(4, (_) => _box(175, double.infinity, 20)),
      ),
    ]));
  }

  Widget _box(double h, double w, double r) => Container(
        height: h,
        width: w,
        decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.04),
            borderRadius: BorderRadius.circular(r)),
      );
}
