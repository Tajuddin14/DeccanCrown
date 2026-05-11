import 'package:auth_test/Cart/SareeCartPage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

class FeaturedCollection extends StatefulWidget {
  @override
  State<FeaturedCollection> createState() => _PattuSareeState();
}

class _PattuSareeState extends State<FeaturedCollection> {
  final CollectionReference fetchData =
  FirebaseFirestore.instance.collection('Featured Collection');

  String? userPhoneNumber;
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  bool isLoggedIn = false;

  // Color scheme
  final Color primaryColor = Color(0xFF2D6A4F);
  final Color accentColor = Color(0xFF74C69D);
  final Color textDarkColor = Color(0xFF1B2021);
  final Color textLightColor = Color(0xFF6B7280);
  final Color errorColor = Color(0xFFE63946);
  final Color bgColor = Color(0xFFF9FAFC);

  @override
  void initState() {
    super.initState();
    _loadUserPhone();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> addToCartWithRetry(DocumentReference itemRef, int retries) async {
    int delayMs = 500; // Initial delay
    for (int attempt = 0; attempt < retries; attempt++) {
      try {
        await itemRef.set({'inCart': true});
        return; // Success
      } catch (e) {
        if (e is FirebaseException && e.code == 'unavailable') {
          await Future.delayed(Duration(milliseconds: delayMs));
          delayMs *= 2; // Exponential backoff
        } else {
          rethrow; // Other errors should be handled differently
        }
      }
    }
    throw Exception('Failed to add to cart after $retries attempts');
  }

  Future<void> _loadUserPhone() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? phone = prefs.getString('userPhone');

      setState(() {
        if (phone != null && phone.isNotEmpty) {
          userPhoneNumber = phone;
          isLoggedIn = true;

          // Clean the phone number to ensure it's a valid document ID
          userPhoneNumber = userPhoneNumber!.replaceAll(RegExp(r'[^\w]'), '');
          // Remove +91 prefix if present
          if (userPhoneNumber!.startsWith('91') &&
              userPhoneNumber!.length > 10) {
            userPhoneNumber = userPhoneNumber!.substring(2);
          }
        } else {
          isLoggedIn = false;
        }
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading user phone: $e');
      setState(() {
        isLoggedIn = false;
        _isLoading = false;
      });
    }
  }

  void _navigateToCart() {
    Navigator.push(
        context, MaterialPageRoute(builder: (context) => SareeCartPage(isLoggedIn: isLoggedIn)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryColor, accentColor],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.2),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
        ),
        title: Text(
          'Featured Collection',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 22,
            color: Colors.white,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 26),
                onPressed: _navigateToCart,
              ),
              if (isLoggedIn)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      )
          : CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.only(top: 90),
              child: Column(
                children: [
                  // Search container with elevation and proper spacing
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 12,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search for sarees...',
                          hintStyle: GoogleFonts.poppins(
                            color: textLightColor,
                            fontSize: 15,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: primaryColor,
                            size: 22,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                            icon: Icon(
                              Icons.clear,
                              color: textLightColor,
                              size: 18,
                            ),
                            onPressed: () {
                              _searchController.clear();
                            },
                          )
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Login status banner - improved visual design
                  if (!isLoggedIn)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.amber.shade100, Colors.amber.shade50],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.amber.shade100.withOpacity(0.4),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.person_outline,
                                color: Colors.amber.shade800,
                                size: 20,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Sign in to place orders and add items to cart',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.amber.shade900,
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios,
                              color: Colors.amber.shade800,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Products grid
          StreamBuilder(
            stream: fetchData.snapshots(),
            builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(
                      color: primaryColor,
                      strokeWidth: 3,
                    ),
                  ),
                );
              }
              if (snapshot.hasError) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline,
                            size: 48, color: errorColor.withOpacity(0.8)),
                        SizedBox(height: 16),
                        Text(
                          'Something went wrong\nPlease try again later',
                          style: GoogleFonts.poppins(fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/empty_collection.png', // Add this asset to your project
                          height: 120,
                          width: 120,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.inventory_2_outlined,
                            size: 80,
                            color: Colors.grey.shade400,
                          ),
                        ),
                        SizedBox(height: 24),
                        Text(
                          'No sarees available',
                          style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: textDarkColor),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Check back soon for new arrivals',
                          style: GoogleFonts.poppins(
                              fontSize: 14, color: textLightColor),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final data = snapshot.data!.docs;

              // Filter based on search query if provided
              final filteredData = _searchQuery.isEmpty
                  ? data
                  : data
                  .where((doc) => doc['name']
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase()))
                  .toList();

              if (filteredData.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off,
                            size: 64, color: Colors.grey.shade400),
                        SizedBox(height: 24),
                        Text(
                          'No results for "$_searchQuery"',
                          style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: textDarkColor),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Try different keywords or browse all products',
                          style: GoogleFonts.poppins(
                              fontSize: 14, color: textLightColor),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 24),
                        TextButton(
                          onPressed: () {
                            _searchController.clear();
                          },
                          style: TextButton.styleFrom(
                            backgroundColor: primaryColor.withOpacity(0.1),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20)
                            ),
                            padding: EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                          child: Text(
                            'Clear Search',
                            style: GoogleFonts.poppins(
                              color: primaryColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 24),
                sliver: SliverGrid(
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.46,
                    crossAxisSpacing: 16.0,
                    mainAxisSpacing: 24.0,
                  ),
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final item = filteredData[index];
                      return ContainerBox(
                        productImages:
                        List<String>.from(item['image_urls']),
                        productName: item['name'],
                        serialNumber: item['Serial Number'],
                        productCost: item['cost'],
                        userPhoneNumber: userPhoneNumber,
                        isLoggedIn: isLoggedIn,
                        // Pass additional data for details page
                        videoUrl: item['video_url'] ?? '',
                        clothInfo: item['cloth_info'] ?? 'Silk',
                        hasBlouse: item['has_blouse'] ?? false,
                        productDetails: item['details'] ?? '',
                        primaryColor: primaryColor,
                        accentColor: accentColor,
                        textDarkColor: textDarkColor,
                        textLightColor: textLightColor,
                        errorColor: errorColor,
                      );
                    },
                    childCount: filteredData.length,
                  ),
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: 80), // Space for FAB
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.3),
              blurRadius: 12,
              offset: Offset(0, 6),
              spreadRadius: 2,
            ),
          ],
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [primaryColor, accentColor],
          ),
        ),
        child: FloatingActionButton.extended(
          onPressed: _navigateToCart,
          icon: Icon(Icons.shopping_cart_outlined, color: Colors.white),
          label: Text(
            'View Cart',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
    );
  }
}

class ContainerBox extends StatefulWidget {
  final List<String> productImages;
  final String productName;
  final String productCost;
  final String serialNumber;
  final String? userPhoneNumber;
  final bool isLoggedIn;
  // Additional properties for details
  final String videoUrl;
  final String clothInfo;
  final bool hasBlouse;
  final String productDetails;
  // Theme colors
  final Color primaryColor;
  final Color accentColor;
  final Color textDarkColor;
  final Color textLightColor;
  final Color errorColor;

  const ContainerBox({
    required this.serialNumber,
    required this.productImages,
    required this.productName,
    required this.productCost,
    required this.userPhoneNumber,
    required this.isLoggedIn,
    this.videoUrl = '',
    this.clothInfo = 'Silk',
    this.hasBlouse = false,
    this.productDetails = '',
    required this.primaryColor,
    required this.accentColor,
    required this.textDarkColor,
    required this.textLightColor,
    required this.errorColor,
  });

  @override
  _ContainerBoxState createState() => _ContainerBoxState();
}

class _ContainerBoxState extends State<ContainerBox> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  bool isAddedToCart = false;
  int _currentPage = 0;
  bool _isHovered = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.isLoggedIn) {
      checkIfInCart();
    }
    _pageController.addListener(() {
      int next = _pageController.page!.round();
      if (_currentPage != next) {
        setState(() {
          _currentPage = next;
        });
      }
    });

    // Set up animation for hover effect
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void checkIfInCart() async {
    if (widget.userPhoneNumber == null) return;

    try {
      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userPhoneNumber)
          .collection('cart')
          .doc(widget.serialNumber);

      final doc = await cartRef.get();
      setState(() {
        isAddedToCart = doc.exists;
      });
    } catch (e) {
      print('Error checking if item is in cart: $e');
    }
  }

  void addToCart() async {
    if (!widget.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Please log in to add items to cart',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          backgroundColor: widget.errorColor,
          behavior: SnackBarBehavior.floating,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: EdgeInsets.all(10),
          action: SnackBarAction(
            label: 'LOG IN',
            textColor: Colors.white,
            onPressed: () {
              // Navigate to login page
            },
          ),
        ),
      );
      return;
    }

    try {
      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userPhoneNumber)
          .collection('cart')
          .doc(widget.serialNumber);

      final doc = await cartRef.get();

      if (doc.exists) {
        cartRef.update({'quantity': FieldValue.increment(1)});
      } else {
        cartRef.set({
          'name': widget.productName,
          'cost': widget.productCost,
          'quantity': 1,
          'image_urls': widget.productImages,
          'serial_number': widget.serialNumber,
          'added_at': FieldValue.serverTimestamp(),
        });
      }

      setState(() {
        isAddedToCart = true;
      });

      // Show success animation or feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 12),
              Text(
                'Added to cart',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          backgroundColor: widget.primaryColor,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: EdgeInsets.all(10),
        ),
      );
    } catch (e) {
      print('Error adding item to cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add item to cart: $e'),
          backgroundColor: widget.errorColor,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(10),
        ),
      );
    }
  }

  void removeFromCart() async {
    if (!widget.isLoggedIn) return;

    try {
      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userPhoneNumber)
          .collection('cart')
          .doc(widget.serialNumber);

      await cartRef.delete();

      setState(() {
        isAddedToCart = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.remove_circle_outline, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Removed from cart',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          backgroundColor: widget.errorColor,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: EdgeInsets.all(10),
        ),
      );
    } catch (e) {
      print('Error removing item from cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove item from cart'),
          backgroundColor: widget.errorColor,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(10),
        ),
      );
    }
  }

  void _navigateToDetailScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SareeDetailScreen(
          productImages: widget.productImages,
          productName: widget.productName,
          productCost: widget.productCost,
          serialNumber: widget.serialNumber,
          userPhoneNumber: widget.userPhoneNumber,
          isLoggedIn: widget.isLoggedIn,
          videoUrl: widget.videoUrl,
          clothInfo: widget.clothInfo,
          hasBlouse: widget.hasBlouse,
          productDetails: widget.productDetails,
          isInCart: isAddedToCart,
          onCartChanged: (inCart) {
            setState(() {
              isAddedToCart = inCart;
            });
          },
          primaryColor: widget.primaryColor,
          accentColor: widget.accentColor,
          textDarkColor: widget.textDarkColor,
          textLightColor: widget.textLightColor,
          errorColor: widget.errorColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) {
        setState(() => _isHovered = true);
        _animationController.forward();
      },
      onExit: (_) {
        setState(() => _isHovered = false);
        _animationController.reverse();
      },
      child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: _isHovered
                          ? widget.primaryColor.withOpacity(0.15)
                          : Colors.black.withOpacity(0.06),
                      blurRadius: _isHovered ? 15 : 8,
                      offset: _isHovered ? Offset(0, 8) : Offset(0, 4),
                      spreadRadius: _isHovered ? 1 : 0,
                    ),
                  ],
                ),
                child: GestureDetector(
                  onTap: _navigateToDetailScreen,
                  child: Card(
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Product image with carousel
                        Stack(
                          children: [
                            AspectRatio(
                              aspectRatio: 0.95,
                              child: PageView.builder(
                                controller: _pageController,
                                itemCount: widget.productImages.length,
                                itemBuilder: (context, index) {
                                  return Hero(
                                    tag: '${widget.serialNumber}_image_$index',
                                    child: CachedNetworkImage(
                                      imageUrl: widget.productImages[index],
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      placeholder: (context, url) => Container(
                                        color: Colors.grey.shade100,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: widget.primaryColor,
                                            strokeWidth: 9,
                                          ),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) => Container(
                                        color: Colors.grey.shade100,
                                        child: Center(
                                          child: Icon(Icons.image_not_supported,
                                              color: Colors.grey.shade400, size: 40),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            // Elegant gradient overlay
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 80,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Colors.black.withOpacity(0.5),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Page indicator with better visibility
                            if (widget.productImages.length > 1)
                              Positioned(
                                bottom: 12,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: SmoothPageIndicator(
                                    controller: _pageController,
                                    count: widget.productImages.length,
                                    effect: ExpandingDotsEffect(
                                      dotHeight: 6,
                                      dotWidth: 6,
                                      activeDotColor: Colors.white,
                                      dotColor: Colors.white.withOpacity(0.4),
                                      spacing: 5,
                                    ),
                                  ),
                                ),
                              ),
                            // Add cart icon position at the top right
                            // Add cart icon position at the top right
                            Positioned(
                              top: 12,
                              right: 12,
                              child: InkWell(
                                onTap: isAddedToCart ? removeFromCart : addToCart,
                                child: Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isAddedToCart
                                        ? widget.primaryColor
                                        : Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.15),
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    isAddedToCart ? Icons.shopping_cart : Icons.add_shopping_cart_outlined,
                                    color: isAddedToCart ? Colors.white : widget.primaryColor,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
// Product details section with improved styling
                        Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.productName,
                                style: GoogleFonts.playfairDisplay(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: widget.textDarkColor,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    '₹${widget.productCost}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: widget.primaryColor,
                                    ),
                                  ),
                                  Spacer(),
                                  Text(
                                    'Serial: ${widget.serialNumber}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: widget.textLightColor,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 10),
                              // Cloth info and blouse indicator
                              Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(horizontal: 0, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: widget.primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  if (widget.hasBlouse)
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: widget.accentColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Blouse',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: widget.accentColor,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              SizedBox(height: 12),
                              // View details button
                              GestureDetector(
                                onTap: _navigateToDetailScreen,
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [widget.primaryColor, widget.accentColor],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: widget.primaryColor.withOpacity(0.2),
                                        blurRadius: 8,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      'View Details',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white,
                                      ),
                                    ),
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
              ),
            );
          }),
    );
  }
}

class SareeDetailScreen extends StatefulWidget {
  final List<String> productImages;
  final String productName;
  final String productCost;
  final String serialNumber;
  final String? userPhoneNumber;
  final bool isLoggedIn;
  final String videoUrl;
  final String clothInfo;
  final bool hasBlouse;
  final String productDetails;
  final bool isInCart;
  final Function(bool) onCartChanged;
  // Theme colors
  final Color primaryColor;
  final Color accentColor;
  final Color textDarkColor;
  final Color textLightColor;
  final Color errorColor;

  const SareeDetailScreen({
    required this.productImages,
    required this.productName,
    required this.productCost,
    required this.serialNumber,
    required this.userPhoneNumber,
    required this.isLoggedIn,
    required this.videoUrl,
    required this.clothInfo,
    required this.hasBlouse,
    required this.productDetails,
    required this.isInCart,
    required this.onCartChanged,
    required this.primaryColor,
    required this.accentColor,
    required this.textDarkColor,
    required this.textLightColor,
    required this.errorColor,
  });

  @override
  _SareeDetailScreenState createState() => _SareeDetailScreenState();
}

class _SareeDetailScreenState extends State<SareeDetailScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool isAddedToCart = false;
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  bool _isVideoLoading = false;
  bool _videoLoadError = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.arrow_back, color: widget.textDarkColor),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isAddedToCart ? Icons.shopping_cart : Icons.shopping_cart_outlined,
                color: isAddedToCart ? widget.primaryColor : widget.textDarkColor,
              ),
            ),
            onPressed: isAddedToCart ? removeFromCart : addToCart,
          ),
          SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image carousel
            Container(
              height: MediaQuery.of(context).size.height * 0.6,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _pageController,
                    itemCount: widget.productImages.length,
                    itemBuilder: (context, index) {
                      return Hero(
                        tag: '${widget.serialNumber}_image_$index',
                        child: CachedNetworkImage(
                          imageUrl: widget.productImages[index],
                          fit: BoxFit.cover,
                          width: double.infinity,
                          placeholder: (context, url) => Container(
                            color: Colors.grey.shade100,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: widget.primaryColor,
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade200,
                            child: Center(
                              child: Icon(
                                Icons.image_not_supported,
                                color: Colors.grey.shade400,
                                size: 60,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  // Gradient overlay at the bottom
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 100,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.6),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Page indicator
                  if (widget.productImages.length > 1)
                    Positioned(
                      bottom: 20,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: SmoothPageIndicator(
                          controller: _pageController,
                          count: widget.productImages.length,
                          effect: ExpandingDotsEffect(
                            dotHeight: 8,
                            dotWidth: 8,
                            activeDotColor: Colors.white,
                            dotColor: Colors.white.withOpacity(0.5),
                            spacing: 6,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Product details section
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.productName,
                              style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: widget.textDarkColor,
                                height: 1.2,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Serial: ${widget.serialNumber}',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: widget.textLightColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${widget.productCost}',
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: widget.primaryColor,
                            ),
                          ),
                          SizedBox(height: 2),
                          if (widget.hasBlouse)
                            Text(
                              'Includes Blouse',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: widget.accentColor,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),

                  SizedBox(height: 16),

                  // Cloth type badge
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: widget.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: widget.primaryColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      widget.clothInfo,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: widget.primaryColor,
                      ),
                    ),
                  ),

                  SizedBox(height: 24),

                  // Divider
                  Container(
                    height: 1,
                    color: Colors.grey.shade200,
                  ),

                  SizedBox(height: 24),

                  // Product details
                  Text(
                    'Description',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: widget.textDarkColor,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    widget.productDetails.isNotEmpty
                        ? widget.productDetails
                        : 'Beautiful handcrafted pattu saree with intricate designs',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: widget.textDarkColor.withOpacity(0.8),
                      height: 1.5,
                    ),
                  ),

                  SizedBox(height: 28),

                  // Video section if available
                  if (widget.videoUrl.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Product Video',
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: widget.textDarkColor,
                          ),
                        ),
                        SizedBox(height: 12),
                        Container(
                          height: 220,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _isVideoLoading
                                ? Center(
                              child: CircularProgressIndicator(
                                color: widget.primaryColor,
                              ),
                            )
                                : _videoLoadError
                                ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: widget.errorColor,
                                    size: 40,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Unable to load video',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            )
                                : _chewieController != null
                                ? Chewie(controller: _chewieController!)
                                : Center(
                              child: Text(
                                'Video unavailable',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton(
            onPressed: isAddedToCart ? removeFromCart : addToCart,
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.white, backgroundColor: isAddedToCart ? Colors.red : widget.primaryColor,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: Text(
              isAddedToCart ? 'REMOVE FROM CART' : 'ADD TO CART',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    isAddedToCart = widget.isInCart;
    _pageController.addListener(() {
      int next = _pageController.page!.round();
      if (_currentPage != next) {
        setState(() {
          _currentPage = next;
        });
      }
    });

    if (widget.videoUrl.isNotEmpty) {
      _initializeVideo();
    }
  }

  Future<void> _initializeVideo() async {
    setState(() {
      _isVideoLoading = true;
      _videoLoadError = false;
    });

    try {
      _videoPlayerController = VideoPlayerController.network(widget.videoUrl);

      // Set volume to 0 before initializing
      _videoPlayerController!.setVolume(0.0);

      await _videoPlayerController!.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController!,
        autoPlay: true,
        allowMuting: true,
        allowFullScreen: true,
        showControls: false,
        looping: true,
        aspectRatio: _videoPlayerController!.value.aspectRatio,
        errorBuilder: (context, errorMessage) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: widget.errorColor, size: 32),
                SizedBox(height: 8),
                Text(
                  'Error loading video',
                  style: GoogleFonts.poppins(color: widget.errorColor),
                ),
              ],
            ),
          );
        },
      );

      setState(() {
        _isVideoLoading = false;
      });
    } catch (e) {
      setState(() {
        _isVideoLoading = false;
        _videoLoadError = true;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  void addToCart() async {
    if (!widget.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Please log in to add items to cart',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          backgroundColor: widget.errorColor,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    try {
      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userPhoneNumber)
          .collection('cart')
          .doc(widget.serialNumber);

      final doc = await cartRef.get();

      if (doc.exists) {
        cartRef.update({'quantity': FieldValue.increment(1)});
      } else {
        cartRef.set({
          'name': widget.productName,
          'cost': widget.productCost,
          'quantity': 1,
          'image_urls': widget.productImages,
          'serial_number': widget.serialNumber,
          'added_at': FieldValue.serverTimestamp(),
        });
      }

      setState(() {
        isAddedToCart = true;
      });
      widget.onCartChanged(true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 12),
              Text(
                'Added to cart',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          backgroundColor: widget.primaryColor,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (e) {
      print('Error adding item to cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add item to cart'),
          backgroundColor: widget.errorColor,
        ),
      );
    }
  }

  void removeFromCart() async {
    if (!widget.isLoggedIn) return;

    try {
      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userPhoneNumber)
          .collection('cart')
          .doc(widget.serialNumber);

      await cartRef.delete();

      setState(() {
        isAddedToCart = false;
      });
      widget.onCartChanged(false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.remove_circle_outline, color: Colors.white),
              SizedBox(width: 12),
              Text(
                'Removed from cart',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          backgroundColor: widget.errorColor,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (e) {
      print('Error removing item from cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove item from cart'),
          backgroundColor: widget.errorColor,
        ),
      );
    }
  }

}