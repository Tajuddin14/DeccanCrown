import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class FoodCatalogService {
  FoodCatalogService._();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final DocumentReference<Map<String, dynamic>> _catalogMetadataRef =
      _firestore.collection('appMetadata').doc('catalog');

  static const List<FoodCategoryConfig> defaultCategories = [
    FoodCategoryConfig(
      id: 'beverages',
      title: 'Beverages',
      collectionPaths: ['Beverages'],
      kicker: 'Cold and refreshing',
      description: 'Fresh coolers, shakes, and house drinks.',
      imageUrl: '',
      sortOrder: 10,
    ),
    FoodCategoryConfig(
      id: 'combos',
      title: 'Combos',
      collectionPaths: ['Combos'],
      kicker: 'Best value',
      description: 'Curated meal bundles for quick ordering.',
      imageUrl: '',
      sortOrder: 20,
    ),
    FoodCategoryConfig(
      id: 'desserts',
      title: 'Desserts',
      collectionPaths: ['Desserts'],
      kicker: 'Sweet finish',
      description: 'Creamy, rich, and ready to indulge.',
      imageUrl: '',
      sortOrder: 30,
    ),
    FoodCategoryConfig(
      id: 'todays-specials',
      title: 'Todays Specials',
      collectionPaths: ['Todays Specials', "Today's Specials", 'TodaySpecials'],
      kicker: 'Chef curated',
      description: 'Limited-time dishes worth trying today.',
      imageUrl: '',
      sortOrder: 40,
    ),
    FoodCategoryConfig(
      id: 'meals',
      title: 'Meals',
      collectionPaths: ['Meals'],
      kicker: 'Everyday comfort',
      description: 'Full plates for lunch and dinner cravings.',
      imageUrl: '',
      sortOrder: 50,
    ),
    FoodCategoryConfig(
      id: 'starters',
      title: 'Starters',
      collectionPaths: ['Starters'],
      kicker: 'Snack first',
      description: 'Light bites and crispy favourites.',
      imageUrl: '',
      sortOrder: 60,
    ),
    FoodCategoryConfig(
      id: 'breakfast',
      title: 'Breakfast',
      collectionPaths: ['Breakfast'],
      kicker: 'Morning picks',
      description: 'Easy, warm, and fast breakfast options.',
      imageUrl: '',
      sortOrder: 70,
    ),
  ];

  static const Map<String, List<String>> _defaultCategoryMatchers = {
    'beverages': ['beverages'],
    'combos': ['combos'],
    'desserts': ['desserts'],
    'todays-specials': ['todays specials', "today's specials", 'todayspecials'],
    'meals': ['meals'],
    'starters': ['starters'],
    'breakfast': ['breakfast'],
  };

  static Future<FoodCatalogResult> loadCatalog() async {
    final categories = await _loadCategoryConfigs();
    final sections = <FoodCategorySection>[];
    for (final category in categories) {
      sections.add(await _loadCategory(category));
    }

    final allItems = sections.expand((section) => section.items).toList();
    final availableItems = allItems.where((item) => item.isAvailable).toList();
    final topBanners = await _loadBanners(const ['top', 'hero', 'home_top']);
    final middleBanners =
        await _loadBanners(const ['middle', 'mid', 'home_middle']);

    final recommended = _rankRecommendations(availableItems);
    final popular = [...availableItems]
      ..sort((a, b) => b.popularityScore.compareTo(a.popularityScore));
    final todaysSpecials = sections
        .firstWhere(
          (section) => section.title == 'Todays Specials',
          orElse: () => FoodCategorySection.empty(
            categories.firstWhere(
              (category) => category.title == 'Todays Specials',
              orElse: () => defaultCategories[3],
            ),
          ),
        )
        .items;

    final cuisineTags = <String>{
      for (final item in allItems) ...item.searchKeywords.take(2),
      for (final section in sections) section.title,
    }.where((tag) => tag.trim().isNotEmpty).take(8).toList();

    return FoodCatalogResult(
      sections: sections,
      recommended: recommended.take(8).toList(),
      popular: popular.take(8).toList(),
      todaysSpecials: todaysSpecials,
      topBanners: topBanners.isNotEmpty ? topBanners : FoodBanner.fallbackTop,
      middleBanners:
          middleBanners.isNotEmpty ? middleBanners : FoodBanner.fallbackMiddle,
      cuisineTags: cuisineTags,
    );
  }

  static Future<List<FoodCategoryConfig>> _loadCategoryConfigs() async {
    final merged = {
      for (final category in defaultCategories) category.id: category,
    };

    try {
      final snapshot = await _firestore.collection('categories').get();

      final customCategories = snapshot.docs
          .map((doc) => FoodCategoryConfig.fromFirestore(doc))
          .where((category) => category.title.isNotEmpty && category.active)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      for (final category in customCategories) {
        final matchedKey = merged.keys.cast<String?>().firstWhere(
              (key) => key != null && _isSameCategory(merged[key]!, category),
              orElse: () => null,
            );

        if (matchedKey != null) {
          merged[matchedKey] = merged[matchedKey]!.mergeWith(category);
        } else {
          merged[category.id] = category;
        }
      }
    } catch (_) {}

    final categories = merged.values.toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return categories;
  }

  static Future<int?> fetchCatalogRevision() async {
    try {
      final snapshot = await _catalogMetadataRef.get();
      final updatedAt = snapshot.data()?['updatedAt'];
      if (updatedAt is Timestamp) return updatedAt.millisecondsSinceEpoch;
    } catch (_) {}
    return null;
  }

  static bool _isSameCategory(
    FoodCategoryConfig existing,
    FoodCategoryConfig incoming,
  ) {
    final existingTokens = {
      existing.id.toLowerCase(),
      existing.title.toLowerCase(),
      ...existing.collectionPaths.map((path) => path.toLowerCase()),
      ...?_defaultCategoryMatchers[existing.id],
    };
    final incomingTokens = {
      incoming.id.toLowerCase(),
      incoming.title.toLowerCase(),
      ...incoming.collectionPaths.map((path) => path.toLowerCase()),
      ...?_defaultCategoryMatchers[incoming.id],
    };
    return existingTokens.any(incomingTokens.contains);
  }

  static List<FoodMenuItem> _rankRecommendations(List<FoodMenuItem> items) {
    final now = DateTime.now();
    final hour = now.hour;
    final mealIntent = hour < 11
        ? 'breakfast'
        : hour < 16
            ? 'meals'
            : hour < 19
                ? 'starters'
                : 'combos';
    final categoryExposure = <String, int>{};
    final ranked = [...items]..sort((a, b) {
        double score(FoodMenuItem item) {
          final category = item.category.toLowerCase();
          final intentBoost = category.contains(mealIntent) ? 18 : 0;
          final fasterPrepBoost = (35 - item.prepTimeMinutes).clamp(0, 18);
          final fairPriceBoost =
              item.numericPrice > 0 && item.numericPrice <= 249 ? 8 : 0;
          return item.recommendationScore +
              intentBoost +
              fasterPrepBoost +
              fairPriceBoost;
        }

        return score(b).compareTo(score(a));
      });

    return ranked.where((item) {
      final key = item.category.toLowerCase();
      final count = categoryExposure[key] ?? 0;
      categoryExposure[key] = count + 1;
      return count < 3;
    }).toList();
  }

  static Future<FoodCategorySection> _loadCategory(
      FoodCategoryConfig config) async {
    try {
      final itemQuery = await _firestore
          .collection('items')
          .where('categoryId', isEqualTo: config.id)
          .limit(24)
          .get();

      final canonicalItems = itemQuery.docs
          .map((doc) => FoodMenuItem.fromFirestore(doc, config.title))
          .where((item) => item.title.isNotEmpty)
          .toList()
        ..sort((a, b) => b.popularityScore.compareTo(a.popularityScore));

      if (canonicalItems.isNotEmpty) {
        return FoodCategorySection(
          title: config.title,
          kicker: config.kicker,
          description: config.description,
          sourceCollection: 'items',
          imageUrl: config.imageUrl,
          items: canonicalItems,
        );
      }
    } catch (_) {}

    for (final path in config.collectionPaths) {
      try {
        final snapshot = await _firestore.collection(path).limit(24).get();
        if (snapshot.docs.isEmpty) continue;

        final items = snapshot.docs
            .map((doc) => FoodMenuItem.fromFirestore(doc, config.title))
            .where((item) => item.title.isNotEmpty)
            .toList()
          ..sort((a, b) => b.popularityScore.compareTo(a.popularityScore));

        if (items.isNotEmpty) {
          return FoodCategorySection(
            title: config.title,
            kicker: config.kicker,
            description: config.description,
            sourceCollection: path,
            imageUrl: config.imageUrl,
            items: items,
          );
        }
      } catch (_) {}
    }

    return FoodCategorySection.empty(config);
  }

  static Future<List<FoodBanner>> _loadBanners(List<String> placements) async {
    const sources = ['appBanners', 'homeBanners', 'promotions'];
    for (final source in sources) {
      try {
        final snapshot = await _firestore
            .collection(source)
            .where('active', isEqualTo: true)
            .limit(24)
            .get();

        final banners = snapshot.docs
            .map((doc) => FoodBanner.fromFirestore(doc))
            .where(
              (banner) =>
                  banner.title.isNotEmpty &&
                  placements.contains(banner.placement.toLowerCase()),
            )
            .toList()
          ..sort((a, b) => a.priority.compareTo(b.priority));

        if (banners.isNotEmpty) return banners;
      } catch (_) {}
    }
    return const [];
  }
}

class FoodCatalogResult {
  const FoodCatalogResult({
    required this.sections,
    required this.recommended,
    required this.popular,
    required this.todaysSpecials,
    required this.topBanners,
    required this.middleBanners,
    required this.cuisineTags,
  });

  final List<FoodCategorySection> sections;
  final List<FoodMenuItem> recommended;
  final List<FoodMenuItem> popular;
  final List<FoodMenuItem> todaysSpecials;
  final List<FoodBanner> topBanners;
  final List<FoodBanner> middleBanners;
  final List<String> cuisineTags;

  Map<String, dynamic> toCacheMap() {
    return {
      'sections': sections.map((section) => section.toCacheMap()).toList(),
      'recommended': recommended.map((item) => item.toCacheMap()).toList(),
      'popular': popular.map((item) => item.toCacheMap()).toList(),
      'todaysSpecials':
          todaysSpecials.map((item) => item.toCacheMap()).toList(),
      'topBanners': topBanners.map((banner) => banner.toCacheMap()).toList(),
      'middleBanners':
          middleBanners.map((banner) => banner.toCacheMap()).toList(),
      'cuisineTags': cuisineTags,
    };
  }

  String toCacheJson() => jsonEncode(toCacheMap());

  static FoodCatalogResult? fromCacheJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return FoodCatalogResult(
        sections: ((decoded['sections'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) => FoodCategorySection.fromCacheMap(
                Map<String, dynamic>.from(item)))
            .toList(),
        recommended: ((decoded['recommended'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) =>
                FoodMenuItem.fromCacheMap(Map<String, dynamic>.from(item)))
            .toList(),
        popular: ((decoded['popular'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) =>
                FoodMenuItem.fromCacheMap(Map<String, dynamic>.from(item)))
            .toList(),
        todaysSpecials: ((decoded['todaysSpecials'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) =>
                FoodMenuItem.fromCacheMap(Map<String, dynamic>.from(item)))
            .toList(),
        topBanners: ((decoded['topBanners'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) =>
                FoodBanner.fromCacheMap(Map<String, dynamic>.from(item)))
            .toList(),
        middleBanners: ((decoded['middleBanners'] as List?) ?? const [])
            .whereType<Map>()
            .map((item) =>
                FoodBanner.fromCacheMap(Map<String, dynamic>.from(item)))
            .toList(),
        cuisineTags: ((decoded['cuisineTags'] as List?) ?? const [])
            .whereType<String>()
            .toList(),
      );
    } catch (_) {
      return null;
    }
  }
}

class FoodCategoryConfig {
  const FoodCategoryConfig({
    required this.id,
    required this.title,
    required this.collectionPaths,
    required this.kicker,
    required this.description,
    required this.imageUrl,
    this.active = true,
    this.isSystem = false,
    this.sortOrder = 999,
  });

  final String id;
  final String title;
  final List<String> collectionPaths;
  final String kicker;
  final String description;
  final String imageUrl;
  final bool active;
  final bool isSystem;
  final int sortOrder;

  factory FoodCategoryConfig.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final title = _pickString(data, const ['title', 'name']);
    final collectionPath = _pickString(
      data,
      const ['collectionPath', 'sourceCollection', 'slug'],
    ).ifEmpty(title);

    return FoodCategoryConfig(
      id: doc.id,
      title: title,
      collectionPaths: [
        collectionPath,
        ..._pickStringList(data, const ['collectionPaths']),
      ].where((value) => value.trim().isNotEmpty).toSet().toList(),
      kicker: _pickString(data, const ['kicker', 'tagline', 'subtitle'])
          .ifEmpty('Featured picks'),
      description: _pickString(data, const ['description', 'details'])
          .ifEmpty('Freshly managed from your admin panel.'),
      imageUrl: _pickImage(data),
      active: _pickBool(data, const ['active', 'enabled'], defaultValue: true),
      isSystem:
          _pickBool(data, const ['isSystem', 'seeded', 'defaultCategory']),
      sortOrder: _pickInt(data, const ['sortOrder', 'priority'], fallback: 999),
    );
  }

  FoodCategoryConfig mergeWith(FoodCategoryConfig incoming) {
    return FoodCategoryConfig(
      id: incoming.id,
      title: incoming.title.ifEmpty(title),
      collectionPaths: incoming.collectionPaths.isNotEmpty
          ? incoming.collectionPaths
          : collectionPaths,
      kicker: incoming.kicker.ifEmpty(kicker),
      description: incoming.description.ifEmpty(description),
      imageUrl: incoming.imageUrl.ifEmpty(imageUrl),
      active: incoming.active,
      isSystem: incoming.isSystem || isSystem,
      sortOrder: incoming.sortOrder,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'name': title,
      'collectionPath': collectionPaths.first,
      'collectionPaths': collectionPaths,
      'kicker': kicker,
      'description': description,
      'imageUrl': imageUrl,
      'sortOrder': sortOrder,
      'active': active,
      'isSystem': isSystem,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

class FoodCategorySection {
  const FoodCategorySection({
    required this.title,
    required this.kicker,
    required this.description,
    required this.sourceCollection,
    required this.imageUrl,
    required this.items,
  });

  factory FoodCategorySection.empty(FoodCategoryConfig config) {
    return FoodCategorySection(
      title: config.title,
      kicker: config.kicker,
      description: config.description,
      sourceCollection: config.collectionPaths.first,
      imageUrl: config.imageUrl,
      items: const [],
    );
  }

  final String title;
  final String kicker;
  final String description;
  final String sourceCollection;
  final String imageUrl;
  final List<FoodMenuItem> items;

  String get heroImage => imageUrl.isNotEmpty
      ? imageUrl
      : items.isNotEmpty
          ? items.first.imageUrl
          : '';
  int get itemCount => items.length;

  Map<String, dynamic> toCacheMap() {
    return {
      'title': title,
      'kicker': kicker,
      'description': description,
      'sourceCollection': sourceCollection,
      'imageUrl': imageUrl,
      'items': items.map((item) => item.toCacheMap()).toList(),
    };
  }

  factory FoodCategorySection.fromCacheMap(Map<String, dynamic> data) {
    return FoodCategorySection(
      title: _pickString(data, const ['title']),
      kicker: _pickString(data, const ['kicker']),
      description: _pickString(data, const ['description']),
      sourceCollection: _pickString(data, const ['sourceCollection']),
      imageUrl: _pickString(data, const ['imageUrl']),
      items: ((data['items'] as List?) ?? const [])
          .whereType<Map>()
          .map((item) =>
              FoodMenuItem.fromCacheMap(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}

class FoodBanner {
  const FoodBanner({
    required this.title,
    required this.subtitle,
    required this.chip,
    required this.placement,
    required this.priority,
    required this.imageUrl,
    required this.videoUrl,
    required this.ctaLabel,
  });

  final String title;
  final String subtitle;
  final String chip;
  final String placement;
  final int priority;
  final String imageUrl;
  final String videoUrl;
  final String ctaLabel;

  Map<String, dynamic> toCacheMap() {
    return {
      'title': title,
      'subtitle': subtitle,
      'chip': chip,
      'placement': placement,
      'priority': priority,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'ctaLabel': ctaLabel,
    };
  }

  factory FoodBanner.fromCacheMap(Map<String, dynamic> data) {
    return FoodBanner(
      title: _pickString(data, const ['title']),
      subtitle: _pickString(data, const ['subtitle']),
      chip: _pickString(data, const ['chip']),
      placement: _pickString(data, const ['placement']).ifEmpty('top'),
      priority: _pickInt(data, const ['priority'], fallback: 99),
      imageUrl: _pickString(data, const ['imageUrl']),
      videoUrl: _pickString(data, const ['videoUrl']),
      ctaLabel: _pickString(data, const ['ctaLabel']).ifEmpty('Explore'),
    );
  }

  factory FoodBanner.fromFirestore(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return FoodBanner(
      title: _pickString(data, const ['title', 'name', 'headline']),
      subtitle: _pickString(data, const ['subtitle', 'description', 'message']),
      chip:
          _pickString(data, const ['chip', 'tag', 'label']).ifEmpty('Featured'),
      placement: _pickString(data, const ['placement', 'slot']).ifEmpty('top'),
      priority: _pickInt(data, const ['priority', 'rank'], fallback: 99),
      imageUrl: _pickString(data, const ['imageUrl', 'image', 'photoUrl']),
      videoUrl: _pickString(data, const ['videoUrl', 'video', 'mediaUrl']),
      ctaLabel: _pickString(data, const ['ctaLabel', 'buttonText'])
          .ifEmpty('Explore'),
    );
  }

  static const fallbackTop = [
    FoodBanner(
      title: 'Free delivery on your first order',
      subtitle: 'Unlock instant savings on meals, desserts, and drinks.',
      chip: 'New-user offer',
      placement: 'top',
      priority: 1,
      imageUrl: '',
      videoUrl: '',
      ctaLabel: 'Explore',
    ),
    FoodBanner(
      title: 'Combos built for quick evenings',
      subtitle: 'Bundle your mains and beverages in one fast checkout.',
      chip: 'Popular right now',
      placement: 'top',
      priority: 2,
      imageUrl: '',
      videoUrl: '',
      ctaLabel: 'View Menu',
    ),
    FoodBanner(
      title: 'Promote launches, deals, and notices',
      subtitle: 'This slider can be driven from Firebase banners later.',
      chip: 'Scalable',
      placement: 'top',
      priority: 3,
      imageUrl: '',
      videoUrl: '',
      ctaLabel: 'See Offers',
    ),
  ];

  static const fallbackMiddle = [
    FoodBanner(
      title: 'Loyalty, weekend, and festival offers',
      subtitle:
          'Keep promotions dynamic instead of hardcoded for one occasion.',
      chip: 'Reusable placement',
      placement: 'middle',
      priority: 1,
      imageUrl: '',
      videoUrl: '',
      ctaLabel: 'Explore',
    ),
    FoodBanner(
      title: 'Send messages to customers',
      subtitle:
          'Use the mid-home banner for app notices and campaign highlights.',
      chip: 'Customer updates',
      placement: 'middle',
      priority: 2,
      imageUrl: '',
      videoUrl: '',
      ctaLabel: 'View',
    ),
  ];
}

class FoodMenuItem {
  const FoodMenuItem({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.numericPrice,
    required this.imageUrl,
    required this.tag,
    required this.raw,
    required this.isAvailable,
    required this.isVeg,
    required this.rating,
    required this.prepTimeMinutes,
    required this.popularityScore,
    required this.offerTag,
    required this.bestSeller,
    required this.recommended,
    required this.searchKeywords,
  });

  factory FoodMenuItem.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    String category,
  ) {
    final data = doc.data();
    final title = _pickString(data, const [
      'name',
      'title',
      'itemName',
      'productName',
      'dishName',
    ]);
    final subtitle = _pickString(data, const [
      'description',
      'subtitle',
      'details',
      'shortDescription',
    ]);
    final offerTag = _pickString(data, const ['offerTag', 'offer', 'dealTag']);
    final bestSeller =
        _pickBool(data, const ['bestSeller', 'bestseller', 'isBestSeller']);
    final recommended = _pickBool(data, const ['recommended', 'isRecommended']);
    final tag = offerTag.ifEmpty(
      _pickString(data, const ['tag', 'badge', 'label', 'category']).ifEmpty(
        bestSeller ? 'Best seller' : 'Fresh pick',
      ),
    );
    final numericPrice = _pickPrice(data);
    final imageUrl = _pickImage(data);
    final rating = _pickDouble(data, const ['rating', 'stars'], fallback: 4.2);
    final prepTimeMinutes = _pickInt(
        data, const ['prepTimeMinutes', 'prepTime', 'etaMinutes'],
        fallback: 25);
    final popularityScore = _pickDouble(
      data,
      const ['popularityScore', 'orderCount', 'soldCount'],
      fallback: bestSeller ? 100 : rating * 10,
    );
    final isAvailable = !_pickBool(data, const ['outOfStock', 'soldOut']) &&
        _pickBool(data, const ['available', 'isAvailable'], defaultValue: true);
    final searchKeywords = [
      title,
      subtitle,
      category,
      _pickString(data, const ['cuisine', 'type']),
      offerTag,
      ..._pickStringList(data, const ['keywords', 'searchKeywords', 'tags']),
    ].where((value) => value.trim().isNotEmpty).toSet().toList();

    return FoodMenuItem(
      id: doc.id,
      category: category,
      title: title,
      subtitle: subtitle,
      price: _formatPrice(numericPrice),
      numericPrice: numericPrice,
      imageUrl: imageUrl,
      tag: tag,
      raw: {
        ...data,
        'id': doc.id,
        'category': category,
      },
      isAvailable: isAvailable,
      isVeg: _pickBool(data, const ['isVeg', 'veg', 'vegetarian']),
      rating: rating,
      prepTimeMinutes: prepTimeMinutes,
      popularityScore: popularityScore,
      offerTag: offerTag,
      bestSeller: bestSeller,
      recommended: recommended,
      searchKeywords: searchKeywords,
    );
  }

  final String id;
  final String category;
  final String title;
  final String subtitle;
  final String price;
  final double numericPrice;
  final String imageUrl;
  final String tag;
  final Map<String, dynamic> raw;
  final bool isAvailable;
  final bool isVeg;
  final double rating;
  final int prepTimeMinutes;
  final double popularityScore;
  final String offerTag;
  final bool bestSeller;
  final bool recommended;
  final List<String> searchKeywords;

  Map<String, dynamic> toCacheMap() {
    return {
      'id': id,
      'category': category,
      'title': title,
      'subtitle': subtitle,
      'price': price,
      'numericPrice': numericPrice,
      'imageUrl': imageUrl,
      'tag': tag,
      'raw': _jsonSafeMap(raw),
      'isAvailable': isAvailable,
      'isVeg': isVeg,
      'rating': rating,
      'prepTimeMinutes': prepTimeMinutes,
      'popularityScore': popularityScore,
      'offerTag': offerTag,
      'bestSeller': bestSeller,
      'recommended': recommended,
      'searchKeywords': searchKeywords,
    };
  }

  factory FoodMenuItem.fromCacheMap(Map<String, dynamic> data) {
    return FoodMenuItem(
      id: _pickString(data, const ['id']),
      category: _pickString(data, const ['category']),
      title: _pickString(data, const ['title']),
      subtitle: _pickString(data, const ['subtitle']),
      price: _pickString(data, const ['price']),
      numericPrice:
          _pickDouble(data, const ['numericPrice', 'priceValue'], fallback: 0),
      imageUrl: _pickString(data, const ['imageUrl']),
      tag: _pickString(data, const ['tag']),
      raw: Map<String, dynamic>.from((data['raw'] as Map?) ?? const {}),
      isAvailable: _pickBool(data, const ['isAvailable'], defaultValue: true),
      isVeg: _pickBool(data, const ['isVeg']),
      rating: _pickDouble(data, const ['rating'], fallback: 4.2),
      prepTimeMinutes: _pickInt(data, const ['prepTimeMinutes'], fallback: 25),
      popularityScore:
          _pickDouble(data, const ['popularityScore'], fallback: 0),
      offerTag: _pickString(data, const ['offerTag']),
      bestSeller: _pickBool(data, const ['bestSeller']),
      recommended: _pickBool(data, const ['recommended']),
      searchKeywords: _pickStringList(data, const ['searchKeywords']),
    );
  }

  double get recommendationScore {
    var score = popularityScore + rating;
    if (recommended) score += 50;
    if (bestSeller) score += 20;
    if (offerTag.isNotEmpty) score += 10;
    if (!isAvailable) score -= 1000;
    return score;
  }

  String get prepLabel => '$prepTimeMinutes mins';

  Map<String, dynamic> toCartPayload() {
    return {
      ...raw,
      'id': id,
      'name': title,
      'description': subtitle,
      'category': category,
      'price': numericPrice,
      'imageUrl': imageUrl,
      'tag': tag,
      'rating': rating,
      'prepTimeMinutes': prepTimeMinutes,
      'isVeg': isVeg,
      'offerTag': offerTag,
      'isAvailable': isAvailable,
    };
  }
}

Map<String, dynamic> _jsonSafeMap(Map<String, dynamic> source) {
  final safe = <String, dynamic>{};
  source.forEach((key, value) {
    safe[key] = _jsonSafeValue(value);
  });
  return safe;
}

dynamic _jsonSafeValue(dynamic value) {
  if (value == null || value is String || value is num || value is bool) {
    return value;
  }
  if (value is Timestamp) {
    return value.millisecondsSinceEpoch;
  }
  if (value is DateTime) {
    return value.toIso8601String();
  }
  if (value is Map) {
    return value.map(
      (key, nestedValue) => MapEntry('$key', _jsonSafeValue(nestedValue)),
    );
  }
  if (value is Iterable) {
    return value.map(_jsonSafeValue).toList();
  }
  return '$value';
}

String _pickString(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return '';
}

List<String> _pickStringList(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    final value = data[key];
    if (value is Iterable) {
      final items = value
          .whereType<String>()
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (items.isNotEmpty) return items;
    }
  }
  return const [];
}

double _pickPrice(Map<String, dynamic> data) {
  for (final key in ['price', 'cost', 'amount', 'salePrice']) {
    final value = data[key];
    if (value is num) return value.toDouble();
    if (value is String) {
      final sanitized = value.replaceAll(RegExp(r'[^0-9.]'), '');
      final parsed = double.tryParse(sanitized);
      if (parsed != null) return parsed;
    }
  }
  return 0;
}

double _pickDouble(
  Map<String, dynamic> data,
  List<String> keys, {
  required double fallback,
}) {
  for (final key in keys) {
    final value = data[key];
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) return parsed;
    }
  }
  return fallback;
}

int _pickInt(
  Map<String, dynamic> data,
  List<String> keys, {
  required int fallback,
}) {
  for (final key in keys) {
    final value = data[key];
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
  }
  return fallback;
}

bool _pickBool(
  Map<String, dynamic> data,
  List<String> keys, {
  bool defaultValue = false,
}) {
  for (final key in keys) {
    final value = data[key];
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
  }
  return defaultValue;
}

String _pickImage(Map<String, dynamic> data) {
  for (final key in ['imageUrl', 'image', 'thumbnail', 'photoUrl']) {
    final value = data[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }

  for (final key in ['image_urls', 'images']) {
    final value = data[key];
    if (value is Iterable) {
      for (final item in value) {
        if (item is String && item.trim().isNotEmpty) return item.trim();
      }
    }
  }
  return '';
}

String _formatPrice(double value) {
  if (value <= 0) return 'Price unavailable';
  if (value == value.roundToDouble()) return 'Rs ${value.toStringAsFixed(0)}';
  return 'Rs ${value.toStringAsFixed(2)}';
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
