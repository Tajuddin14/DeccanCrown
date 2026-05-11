import re

path = r'c:\Projects\Fashionables\lib\Sarees\Interface.dart'
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

# 1. Update the Search Bar position and remove stickiness
# Remove the old sticky search block
old_search_block_re = r'''                   // Sticky Search\n                   SliverPersistentHeader\(\n                     pinned: true,\n                     delegate: _StickyHeaderDelegate\(\n                       minHeight: 70,\n                       maxHeight: 70,\n                       child: Container\(\n                         color: PremiumTheme\.bg,\n                         padding: const EdgeInsets\.symmetric\(horizontal: 16, vertical: 8\),\n                         child: _buildSearch\(\),\n                       \),\n                     \),\n                   \),\n'''
text = re.sub(old_search_block_re, '', text)

# Insert it beneath topPromoCarousel
# The anchor: `_buildPromoCarousel( ... )`
anchor = r'''                               _buildPromoCarousel(
                                 controller: _topPromoController,
                                 banners: _topBanners,
                                 index: _topPromoIndex,
                                 onChanged: (i) => setState(() => _topPromoIndex = i),
                               ),'''

new_search = r'''                               _buildPromoCarousel(
                                 controller: _topPromoController,
                                 banners: _topBanners,
                                 index: _topPromoIndex,
                                 onChanged: (i) => setState(() => _topPromoIndex = i),
                               ),
                               const SizedBox(height: 20),
                               _buildSearch(),'''

if anchor in text:
    text = text.replace(anchor, new_search)

# 2. Add SafeArea to body
find_body = r'''      body: _loading
          ? _buildLoadingState()
          : RefreshIndicator(
              color: PremiumTheme.accent,
              backgroundColor: PremiumTheme.surface,
              onRefresh: () async {
                await _loadCatalog();
                await _loadCartCount();
              },
              child: CustomScrollView('''
replace_body = r'''      body: SafeArea(
        bottom: false,
        child: _loading
          ? _buildLoadingState()
          : RefreshIndicator(
              color: PremiumTheme.accent,
              backgroundColor: PremiumTheme.surface,
              onRefresh: () async {
                await _loadCatalog();
                await _loadCartCount();
              },
              child: CustomScrollView('''
if find_body in text:
    text = text.replace(find_body, replace_body)

# Don't forget to close SafeArea
find_body_close = r'''                ],
              ),
            ),
    );'''
replace_body_close = r'''                ],
              ),
            ),
      ),
    );'''
if find_body_close in text:
    text = text.replace(find_body_close, replace_body_close)

# 3. Update _buildLoadingState to use DeccanCrownLoader
old_loading = r'''  Widget _buildLoadingState() {
     return Scaffold(
       backgroundColor: PremiumTheme.bg,
       body: SafeArea(
         child: Padding(
            padding: const EdgeInsets.all(16),
            child: const ShimmerSkeletonUI(),
         ),
       ),
     );
  }'''
new_loading = r'''  Widget _buildLoadingState() {
     return const Scaffold(
       backgroundColor: PremiumTheme.bg,
       body: SafeArea(
         child: DeccanCrownLoader(message: 'Getting the freshest items for you'),
       ),
     );
  }'''
if old_loading in text:
    text = text.replace(old_loading, new_loading)

# 4. Completely replace _buildPromoCarousel
promo_re = r'  Widget _buildPromoCarousel\(\{.*?return Column\(\s*children: \[\s*Row\(\s*mainAxisAlignment: MainAxisAlignment.center,.*?\]\);\s*\}'
new_promo = r'''  Widget _buildPromoCarousel({
    required PageController controller,
    required List<FoodBanner> banners,
    required int index,
    required ValueChanged<int> onChanged,
    bool compact = false,
  }) {
    final height = compact ? 160.0 : 185.0;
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
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: PremiumTheme.surface,
                    borderRadius: BorderRadius.circular(_kRadiusLg),
                    border: Border.all(color: PremiumTheme.border),
                  ),
                  child: Stack(
                     fit: StackFit.expand,
                     children: [
                        // Background media
                        _BannerMedia(banner: banner, iconSize: 0),
                        
                        // Dark overlay for text
                        Container(
                          decoration: BoxDecoration(
                             gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                                stops: const [0.3, 1.0],
                             ),
                          ),
                        ),
                        
                        // Text Content
                        Padding(
                           padding: const EdgeInsets.all(18),
                           child: Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             mainAxisAlignment: MainAxisAlignment.end,
                             children: [
                                if (banner.chip.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: PremiumTheme.accent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(banner.chip, style: PremiumTheme.bodyStyle(size: 10, weight: FontWeight.w700, color: Colors.white)),
                                  ),
                                const SizedBox(height: 8),
                                Text(banner.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                                    style: PremiumTheme.titleStyle(size: compact ? 17 : 19, color: Colors.white)),
                                const SizedBox(height: 4),
                                Text(banner.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                                    style: PremiumTheme.bodyStyle(size: 12, color: Colors.white.withOpacity(0.85))),
                             ],
                           ),
                        ),
                     ]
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
  }'''

text = re.sub(promo_re, new_promo, text, flags=re.DOTALL)

with open(path, 'w', encoding='utf-8') as f:
    f.write(text)

print("Modification step 4 complete.")
