import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/food_cart.dart';
import '../../host/food_host.dart';
import '../providers.dart';
import '../routes.dart';
import '../widgets/common.dart';

/// The food cart: one outlet's items, quantities, bill and checkout.
class FoodCartScreen extends ConsumerStatefulWidget {
  const FoodCartScreen({super.key});

  @override
  ConsumerState<FoodCartScreen> createState() => _FoodCartScreenState();
}

class _FoodCartScreenState extends ConsumerState<FoodCartScreen> {
  bool _placing = false;

  Future<void> _checkout(FoodCart cart) async {
    final host = ref.read(foodHostProvider);
    if (!await host.isLoggedIn()) {
      if (mounted) host.openLogin(context, returnTo: FoodRoutePaths.cart);
      return;
    }
    if (!mounted) return;
    setState(() => _placing = true);
    try {
      final placed = await host.checkout(context, cart);
      if (placed) {
        ref.read(foodCartProvider.notifier).clear();
        if (mounted) context.go(FoodRoutePaths.home);
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(foodCartProvider);
    final host = ref.watch(foodHostProvider);
    final r = cart.restaurant;

    return Scaffold(
      backgroundColor: FoodColors.background,
      appBar: AppBar(
        backgroundColor: FoodColors.background,
        foregroundColor: FoodColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go(FoodRoutePaths.home),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your cart', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            if (r != null)
              Text(r.name, style: const TextStyle(fontSize: 12.5, color: FoodColors.muted, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
      body: cart.isEmpty ? _empty(context) : _filled(context, cart, host),
      bottomNavigationBar: cart.isEmpty ? null : _payBar(context, cart),
    );
  }

  Widget _empty(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(color: primary.withValues(alpha: 0.08), shape: BoxShape.circle),
              child: Icon(Icons.shopping_bag_outlined, size: 50, color: primary),
            ),
            const SizedBox(height: 20),
            const Text('Your cart is empty', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: FoodColors.ink)),
            const SizedBox(height: 6),
            const Text('Good food is waiting. Add a few dishes from the menu.',
                textAlign: TextAlign.center, style: TextStyle(color: FoodColors.muted, height: 1.4)),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => context.go(FoodRoutePaths.home),
              child: const Text('Browse the menu'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filled(BuildContext context, FoodCart cart, FoodHost host) {
    final primary = Theme.of(context).colorScheme.primary;
    final r = cart.restaurant!;
    final minimum = r.minOrderAmount;
    final short = cart.shortOfMinimum;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        // Outlet
        FoodCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: primary.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)),
                child: Icon(Icons.storefront_rounded, color: primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: FoodColors.ink)),
                    if (r.address.isNotEmpty)
                      Text(r.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: FoodColors.muted)),
                  ],
                ),
              ),
              if (r.prepTimeMin != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: FoodColors.background, borderRadius: BorderRadius.circular(10)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.schedule_rounded, size: 14, color: FoodColors.muted),
                    const SizedBox(width: 4),
                    Text('${r.prepTimeMin} min',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FoodColors.ink)),
                  ]),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Minimum order progress
        if (short > 0 && minimum > 0) ...[
          FoodCard(
            color: const Color(0xFFFFF5E6),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFF9A5B00)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Add ${formatRupees(short)} more to place your order',
                        style: const TextStyle(color: Color(0xFF9A5B00), fontWeight: FontWeight.w700, fontSize: 13.5)),
                  ),
                ]),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (cart.itemTotal / minimum).clamp(0, 1).toDouble(),
                    minHeight: 6,
                    backgroundColor: const Color(0xFFFFE2B8),
                    color: const Color(0xFFE08A00),
                  ),
                ),
                const SizedBox(height: 6),
                Text('Minimum order is ${formatRupees(minimum)}',
                    style: const TextStyle(color: Color(0xFF9A5B00), fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Items
        FoodCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            children: [
              for (final (i, line) in cart.lines.indexed) ...[
                if (i > 0) const Divider(height: 1, color: FoodColors.hairline),
                _LineRow(line: line),
              ],
              const Divider(height: 1, color: FoodColors.hairline),
              InkWell(
                onTap: () => context.go(FoodRoutePaths.home),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline_rounded, color: primary, size: 20),
                      const SizedBox(width: 8),
                      Text('Add more items', style: TextStyle(color: primary, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Icon(Icons.chevron_right_rounded, color: primary),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Bill
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text('Bill summary', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: FoodColors.ink)),
        ),
        FoodCard(
          child: Column(
            children: [
              _BillRow('Item total', cart.itemTotal),
              if (cart.packagingFee > 0) _BillRow('Packaging', cart.packagingFee),
              if (cart.gst > 0) _BillRow('GST (${_pct(r.gstPct)}%)', cart.gst),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Row(children: [
                  Icon(Icons.delivery_dining_rounded, size: 16, color: FoodColors.faint),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text('Delivery fee is added at checkout, based on your address.',
                        style: TextStyle(fontSize: 12, color: FoodColors.faint)),
                  ),
                ]),
              ),
              const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: _DashedLine()),
              _BillRow('To pay', cart.total, bold: true),
            ],
          ),
        ),
        if (!r.isOpen) ...[
          const SizedBox(height: 12),
          const FoodCard(
            color: Color(0xFFFFEEEC),
            padding: EdgeInsets.all(14),
            child: Text('This outlet is closed right now, so ordering is paused.',
                style: TextStyle(color: Color(0xFFB3261E), fontWeight: FontWeight.w600)),
          ),
        ],
      ],
    );
  }

  Widget _payBar(BuildContext context, FoodCart cart) {
    final open = cart.restaurant?.isOpen ?? false;
    final enabled = open && cart.shortOfMinimum <= 0 && !_placing;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, -6))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatRupees(cart.total),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: FoodColors.ink)),
                  const Text('TOTAL', style: TextStyle(fontSize: 11, letterSpacing: 1, color: FoodColors.muted, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: enabled ? () => _checkout(cart) : null,
                    child: _placing
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                !open ? 'Outlet is closed' : 'Proceed to pay',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                              if (open) ...[const SizedBox(width: 6), const Icon(Icons.arrow_forward_rounded, size: 20)],
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _pct(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

class _LineRow extends ConsumerWidget {
  const _LineRow({required this.line});

  final FoodCartLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(foodCartProvider.notifier);
    final primary = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 3), child: FoodTypeMark(line.item.foodType, size: 14)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: FoodColors.ink)),
                if (line.addons.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(line.addonSummary, style: const TextStyle(fontSize: 12.5, color: FoodColors.muted)),
                  ),
                const SizedBox(height: 4),
                Text(formatRupees(line.unitPrice), style: const TextStyle(fontSize: 13, color: FoodColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                height: 34,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Step(icon: Icons.remove_rounded, tooltip: 'Remove one', onTap: () => notifier.setQuantity(line.key, line.quantity - 1)),
                    SizedBox(
                      width: 22,
                      child: Text('${line.quantity}',
                          textAlign: TextAlign.center, style: TextStyle(color: primary, fontWeight: FontWeight.w800)),
                    ),
                    _Step(icon: Icons.add_rounded, tooltip: 'Add one', onTap: () => notifier.setQuantity(line.key, line.quantity + 1)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(formatRupees(line.lineTotal),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: FoodColors.ink)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 32, height: 34, child: Icon(icon, size: 17, color: Theme.of(context).colorScheme.primary)),
        ),
      );
}

class _BillRow extends StatelessWidget {
  const _BillRow(this.label, this.amount, {this.bold = false});

  final String label;
  final num amount;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
      color: bold ? FoodColors.ink : const Color(0xFF3A3A42),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(formatRupees(amount), style: style),
        ],
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final count = (constraints.maxWidth / 8).floor();
          return Row(
            children: List.generate(
              count,
              (_) => Expanded(
                child: Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 2), color: FoodColors.hairline),
              ),
            ),
          );
        },
      );
}
