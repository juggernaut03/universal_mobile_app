import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities.dart';
import '../../host/food_host.dart';
import '../providers.dart';
import '../routes.dart';
import '../widgets/cart_bar.dart';
import '../widgets/common.dart';
import '../widgets/food_bottom_nav.dart';
import '../widgets/menu_item_tile.dart';

/// Food home: the brand's menu at the customer's outlet.
///
/// A food tenant is one restaurant brand with several outlets. The outlet
/// comes from the host's pincode/outlet flow (as for retail stores), so the
/// customer lands straight on the menu, priced and stocked for their outlet,
/// and can change outlet from the header.
class FoodHomeScreen extends ConsumerStatefulWidget {
  const FoodHomeScreen({super.key});

  @override
  ConsumerState<FoodHomeScreen> createState() => _FoodHomeScreenState();
}

class _FoodHomeScreenState extends ConsumerState<FoodHomeScreen> {
  static const _tabsHeight = 60.0;

  final _scroll = ScrollController();
  final _search = TextEditingController();
  final Map<String, GlobalKey> _sectionKeys = {};
  final Map<String, GlobalKey> _tabKeys = {};

  String _query = '';
  bool _vegOnly = false;
  String? _activeCategory;
  bool _collapsed = false;
  bool _jumping = false;
  List<MenuCategory> _visible = const [];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  double get _expandedHeight => 236 + (ref.read(foodHostProvider).showVerticalSwitcher ? 48 : 0);

  double get _pinnedBottom => MediaQuery.paddingOf(context).top + kToolbarHeight + _tabsHeight;

  void _onScroll() {
    final collapsed = _scroll.offset > _expandedHeight - kToolbarHeight - 24;
    String? active = _activeCategory;
    if (!_jumping) {
      for (final c in _visible) {
        final box = _sectionKeys[c.id]?.currentContext?.findRenderObject() as RenderBox?;
        if (box == null || !box.attached) continue;
        if (box.localToGlobal(Offset.zero).dy <= _pinnedBottom + 12) active = c.id;
      }
      if (active == null && _visible.isNotEmpty) active = _visible.first.id;
    }
    if (collapsed != _collapsed || active != _activeCategory) {
      final tabChanged = active != _activeCategory;
      setState(() {
        _collapsed = collapsed;
        _activeCategory = active;
      });
      if (tabChanged) _revealTab(active);
    }
  }

  void _revealTab(String? id) {
    final ctx = _tabKeys[id]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, alignment: 0.35, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  Future<void> _jumpTo(String categoryId) async {
    final box = _sectionKeys[categoryId]?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    setState(() => _activeCategory = categoryId);
    _revealTab(categoryId);
    final target = (_scroll.offset + box.localToGlobal(Offset.zero).dy - _pinnedBottom - 4)
        .clamp(0.0, _scroll.position.maxScrollExtent);
    _jumping = true;
    await _scroll.animateTo(target, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    _jumping = false;
  }

  List<MenuCategory> _filter(RestaurantMenu menu) {
    final q = _query.trim().toLowerCase();
    return [
      for (final c in menu.categories)
        MenuCategory(
          id: c.id,
          name: c.name,
          items: c.items
              .where((i) => !_vegOnly || i.foodType == FoodType.veg)
              .where((i) => q.isEmpty || i.name.toLowerCase().contains(q) || i.description.toLowerCase().contains(q))
              .toList(),
        ),
    ].where((c) => c.items.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final host = ref.watch(foodHostProvider);
    final storeCode = ref.watch(currentFoodStoreCodeProvider);
    final menuAsync = storeCode == null ? null : ref.watch(restaurantMenuProvider(storeCode));
    final menu = menuAsync?.valueOrNull;
    _visible = menu == null ? const [] : _filter(menu);

    return Scaffold(
      backgroundColor: FoodColors.background,
      extendBody: true,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The nav bar below already handles the bottom inset.
          MediaQuery.removePadding(context: context, removeBottom: true, child: const FoodCartBar()),
          const FoodBottomNav(current: FoodTab.menu),
        ],
      ),
      body: RefreshIndicator(
        edgeOffset: _expandedHeight,
        onRefresh: () async {
          if (storeCode == null) return;
          ref.invalidate(restaurantMenuProvider(storeCode));
          await ref.read(restaurantMenuProvider(storeCode).future);
        },
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            _header(context, host, menu),
            if (storeCode == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _Message(
                  icon: Icons.location_on_rounded,
                  title: 'Where should we deliver?',
                  body: 'Choose your pincode to see the menu at your nearest outlet.',
                  action: 'Choose location',
                  onAction: () => context.push(host.changeOutletPath),
                ),
              )
            else
              ...menuAsync!.when(
                loading: () => const [_SkeletonSliver()],
                error: (error, _) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _Message(
                      icon: Icons.cloud_off_rounded,
                      title: 'Could not load the menu',
                      body: 'Check your connection and try again.',
                      action: 'Retry',
                      onAction: () => ref.invalidate(restaurantMenuProvider(storeCode)),
                    ),
                  ),
                ],
                data: (menu) => _menuSlivers(context, menu),
              ),
            SliverToBoxAdapter(child: SizedBox(height: 190 + MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- header

  Widget _header(BuildContext context, FoodHost host, RestaurantMenu? menu) {
    final scheme = Theme.of(context).colorScheme;
    final r = menu?.restaurant;
    final brand = host.brandName.isNotEmpty ? host.brandName : host.foodLabel;
    final itemCount = ref.watch(foodCartProvider.select((c) => c.itemCount));

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: _expandedHeight,
      backgroundColor: scheme.primary,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: AnimatedOpacity(
        opacity: _collapsed ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(brand, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            if (r != null)
              Text(_outletArea(r),
                  style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85), fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      actions: [
        _CircleAction(
          icon: Icons.shopping_bag_outlined,
          tooltip: 'Food cart',
          badge: itemCount,
          onTap: () => context.push(FoodRoutePaths.cart),
        ),
        const SizedBox(width: 12),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [StretchMode.zoomBackground],
        background: _Hero(
          brand: brand,
          restaurant: r,
          outletArea: r == null ? null : _outletArea(r),
          host: host,
          onChangeOutlet: () => context.push(host.changeOutletPath),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ menu

  List<Widget> _menuSlivers(BuildContext context, RestaurantMenu menu) {
    final r = menu.restaurant;
    final bestsellers = _query.isEmpty
        ? menu.categories
            .expand((c) => c.items)
            .where((i) => i.isBestseller && i.isAvailable && (!_vegOnly || i.foodType == FoodType.veg))
            .toList()
        : const <MenuItem>[];

    return [
      SliverToBoxAdapter(child: _searchRow(r)),
      if (_visible.length > 1)
        SliverPersistentHeader(
          pinned: true,
          delegate: _TabsDelegate(
            height: _tabsHeight,
            child: _CategoryTabs(
              categories: _visible,
              active: _activeCategory ?? _visible.first.id,
              keys: _tabKeys,
              onTap: _jumpTo,
            ),
          ),
        ),
      if (!r.isOpen)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: FoodCard(
              color: const Color(0xFFFFEEEC),
              padding: const EdgeInsets.all(14),
              child: Row(children: const [
                Icon(Icons.schedule_rounded, color: Color(0xFFB3261E), size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text('This outlet is closed right now. You can browse, but ordering is paused.',
                      style: TextStyle(color: Color(0xFFB3261E), fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ),
        ),
      if (bestsellers.isNotEmpty) ...[
        const SliverToBoxAdapter(
          child: _SectionTitle(title: 'Bestsellers', subtitle: 'Most ordered at this outlet', icon: Icons.local_fire_department_rounded),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 216,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: bestsellers.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) => BestsellerCard(item: bestsellers[i], menu: menu),
            ),
          ),
        ),
      ],
      for (final category in _visible)
        SliverToBoxAdapter(
          child: Column(
            key: _sectionKeys.putIfAbsent(category.id, () => GlobalKey()),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(
                title: category.name,
                subtitle: '${category.items.length} item${category.items.length == 1 ? '' : 's'}',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FoodCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, item) in category.items.indexed) ...[
                        if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16, color: FoodColors.hairline),
                        MenuItemTile(item: item, menu: menu),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      if (_visible.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: _Message(
            icon: Icons.search_off_rounded,
            title: 'No dishes found',
            body: _query.isNotEmpty ? 'Nothing matches “$_query”. Try another name.' : 'Try turning off the veg filter.',
          ),
        ),
    ];
  }

  Widget _searchRow(Restaurant r) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: FoodColors.softShadow,
              ),
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 15, color: FoodColors.ink),
                decoration: InputDecoration(
                  hintText: 'Search for dishes',
                  hintStyle: const TextStyle(color: FoodColors.faint, fontSize: 15),
                  prefixIcon: Icon(Icons.search_rounded, color: primary),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded, color: FoodColors.muted),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          if (!r.vegOnly) ...[
            const SizedBox(width: 10),
            _VegToggle(value: _vegOnly, onChanged: (v) => setState(() => _vegOnly = v)),
          ],
        ],
      ),
    );
  }

  /// "Udupi Tiffin House - FC Road" -> "FC Road" when the brand prefixes it.
  static String _outletArea(Restaurant r) {
    final prefix = '${r.brandName} - ';
    return r.brandName.isNotEmpty && r.name.startsWith(prefix) ? r.name.substring(prefix.length) : r.name;
  }
}

// ---------------------------------------------------------------- widgets

class _Hero extends StatelessWidget {
  const _Hero({
    required this.brand,
    required this.restaurant,
    required this.outletArea,
    required this.host,
    required this.onChangeOutlet,
  });

  final String brand;
  final Restaurant? restaurant;
  final String? outletArea;
  final FoodHost host;
  final VoidCallback onChangeOutlet;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final deep = Color.lerp(scheme.primary, Colors.black, 0.28)!;
    final r = restaurant;
    final top = MediaQuery.paddingOf(context).top;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (r != null && r.coverUrl.isNotEmpty) ...[
          FoodImage(url: r.coverUrl, label: brand, radius: 0),
          // Brand-tinted scrim so the white text stays readable on any photo.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  deep.withValues(alpha: 0.55),
                  deep.withValues(alpha: 0.92),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
        ] else
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(scheme.primary, Colors.white, 0.08)!, deep],
              ),
            ),
          ),
        if (r == null || r.coverUrl.isEmpty) ...[
          // Soft decorative circles when there is no cover photo.
          Positioned(right: -60, top: -30, child: _Blob(size: 220, alpha: 0.10)),
          Positioned(right: 40, top: 90, child: _Blob(size: 90, alpha: 0.08)),
          Positioned(left: -40, bottom: 20, child: _Blob(size: 140, alpha: 0.06)),
        ],
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            height: 22,
            decoration: const BoxDecoration(
              color: FoodColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, top + 12, 20, 38),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (host.showVerticalSwitcher) ...[
                SizedBox(
                  width: 240,
                  child: VerticalSwitcher(
                    retailLabel: host.retailLabel,
                    foodLabel: host.foodLabel,
                    foodSelected: true,
                    onDark: true,
                    onRetail: () => context.go(host.retailHomePath),
                    onFood: () {},
                  ),
                ),
                const Spacer(),
              ],
              Text(
                brand,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.4),
              ),
              const SizedBox(height: 10),
              Material(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(30),
                child: InkWell(
                  onTap: onChangeOutlet,
                  borderRadius: BorderRadius.circular(30),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_rounded, color: Colors.white, size: 17),
                        const SizedBox(width: 5),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 230),
                          child: Text(
                            outletArea == null ? 'Choose your outlet' : 'Delivering from $outletArea',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (r != null)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (r.ratingAvg != null)
                      _HeroFact(icon: Icons.star_rounded, text: '${r.ratingAvg!.toStringAsFixed(1)}${r.ratingCount > 0 ? ' (${_count(r.ratingCount)})' : ''}'),
                    if (r.prepTimeMin != null) _HeroFact(icon: Icons.schedule_rounded, text: '${r.prepTimeMin} min'),
                    if (r.costForTwo != null) _HeroFact(icon: Icons.payments_outlined, text: '${formatRupees(r.costForTwo!)} for two'),
                    if (r.vegOnly) const _HeroFact(icon: Icons.eco_rounded, text: 'Pure veg'),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  static String _count(int n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.alpha});

  final double size;
  final double alpha;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: alpha)),
      );
}

class _HeroFact extends StatelessWidget {
  const _HeroFact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 5),
            Text(text, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, required this.tooltip, required this.onTap, this.badge = 0});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.18),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: Colors.white, size: 22),
                if (badge > 0)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      constraints: const BoxConstraints(minWidth: 17),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                      child: Text('$badge',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: primary, fontSize: 10.5, fontWeight: FontWeight.w800)),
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

class _VegToggle extends StatelessWidget {
  const _VegToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        label: 'Veg only',
        child: GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: value ? const Color(0xFFE7F6EC) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: value ? FoodColors.veg : Colors.transparent, width: 1.4),
              boxShadow: FoodColors.softShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FoodTypeMark(FoodType.veg, size: 14),
                const SizedBox(width: 6),
                Text('Veg',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13.5, color: value ? FoodColors.veg : FoodColors.ink)),
              ],
            ),
          ),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle, this.icon});

  final String title;
  final String? subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (icon != null) ...[
              Icon(icon, color: FoodColors.bestseller, size: 22),
              const SizedBox(width: 6),
            ],
            Text(title,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: FoodColors.ink, letterSpacing: -0.3)),
            if (subtitle != null) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(subtitle!, style: const TextStyle(fontSize: 13, color: FoodColors.muted)),
              ),
            ],
          ],
        ),
      );
}

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({required this.categories, required this.active, required this.keys, required this.onTap});

  final List<MenuCategory> categories;
  final String active;
  final Map<String, GlobalKey> keys;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      children: [
        for (final c in categories)
          Padding(
            key: keys.putIfAbsent(c.id, () => GlobalKey()),
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onTap(c.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.id == active ? primary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.id == active ? primary : FoodColors.hairline),
                ),
                child: Text(
                  c.name,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: c.id == active ? Colors.white : FoodColors.ink,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  _TabsDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Container(
        decoration: BoxDecoration(
          color: FoodColors.background,
          boxShadow: overlapsContent || shrinkOffset > 0
              ? const [BoxShadow(color: Color(0x12000000), blurRadius: 8, offset: Offset(0, 3))]
              : null,
        ),
        child: child,
      );

  @override
  bool shouldRebuild(_TabsDelegate oldDelegate) => true;
}

/// Grey placeholder cards while the menu loads.
class _SkeletonSliver extends StatelessWidget {
  const _SkeletonSliver();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: const Color(0xFFE9E9EE), borderRadius: BorderRadius.circular(8)),
        );
    return SliverList.list(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), child: bar(double.infinity, 50)),
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: FoodCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [bar(60, 12), const SizedBox(height: 12), bar(150, 16), const SizedBox(height: 10), bar(50, 14), const SizedBox(height: 12), bar(190, 12)],
                    ),
                  ),
                  const SizedBox(width: 16),
                  bar(110, 110),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.body, this.action, this.onAction});

  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(color: primary.withValues(alpha: 0.08), shape: BoxShape.circle),
            child: Icon(icon, size: 40, color: primary),
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: FoodColors.ink)),
          const SizedBox(height: 6),
          Text(body, textAlign: TextAlign.center, style: const TextStyle(color: FoodColors.muted, height: 1.4)),
          if (action != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onAction,
              child: Text(action!),
            ),
          ],
        ],
      ),
    );
  }
}
