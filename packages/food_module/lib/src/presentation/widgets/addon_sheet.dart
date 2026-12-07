import 'package:flutter/material.dart';

import '../../domain/entities.dart';
import '../../domain/food_cart.dart';
import 'common.dart';

/// Bottom sheet for choosing an item's add-ons. Returns the chosen add-ons,
/// or null if the customer closed it.
Future<List<SelectedAddon>?> showAddonSheet(
  BuildContext context, {
  required MenuItem item,
  required List<AddonGroup> groups,
}) {
  return showModalBottomSheet<List<SelectedAddon>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: FoodColors.background,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _AddonSheet(item: item, groups: groups),
  );
}

class _AddonSheet extends StatefulWidget {
  const _AddonSheet({required this.item, required this.groups});

  final MenuItem item;
  final List<AddonGroup> groups;

  @override
  State<_AddonSheet> createState() => _AddonSheetState();
}

class _AddonSheetState extends State<_AddonSheet> {
  // group id -> chosen option ids, in tap order.
  final Map<String, List<String>> _chosen = {};

  @override
  void initState() {
    super.initState();
    // Preselect the first available option of required single-choice groups,
    // so the common order is one tap.
    for (final group in widget.groups) {
      final first = group.options.where((o) => o.isAvailable).firstOrNull;
      if (group.isRequired && group.isSingleChoice && first != null) {
        _chosen[group.id] = [first.id];
      }
    }
  }

  List<SelectedAddon> get _selection => [
        for (final group in widget.groups)
          for (final id in _chosen[group.id] ?? const <String>[])
            SelectedAddon(
              groupId: group.id,
              groupName: group.name,
              option: group.options.firstWhere((o) => o.id == id),
            ),
      ];

  String? get _problem {
    try {
      FoodCart.validateAddons(widget.groups, _selection);
      return null;
    } on AddonSelectionException catch (e) {
      return e.message;
    }
  }

  num get _total => widget.item.price + _selection.fold<num>(0, (s, a) => s + a.option.price);

  void _toggle(AddonGroup group, AddonOption option) {
    setState(() {
      final list = _chosen.putIfAbsent(group.id, () => []);
      if (group.isSingleChoice) {
        _chosen[group.id] = [option.id];
      } else if (list.contains(option.id)) {
        list.remove(option.id);
      } else if (list.length < group.maxSelect) {
        list.add(option.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final problem = _problem;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.4,
      maxChildSize: 0.94,
      builder: (context, controller) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Row(
                  children: [
                    FoodImage(url: widget.item.imageUrl, label: widget.item.name, width: 64, height: 64, radius: 14),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            FoodTypeMark(widget.item.foodType, size: 14),
                            const SizedBox(width: 6),
                            const Text('Customise',
                                style: TextStyle(fontSize: 12, color: FoodColors.muted, fontWeight: FontWeight.w600)),
                          ]),
                          const SizedBox(height: 4),
                          Text(widget.item.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: FoodColors.ink)),
                          Text(formatRupees(widget.item.price),
                              style: const TextStyle(fontSize: 14, color: FoodColors.muted, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                for (final group in widget.groups) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(group.name,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: FoodColors.ink)),
                              const SizedBox(height: 2),
                              Text(group.rule, style: const TextStyle(fontSize: 12.5, color: FoodColors.muted)),
                            ],
                          ),
                        ),
                        _Tag(required: group.isRequired),
                      ],
                    ),
                  ),
                  FoodCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        for (final (i, option) in group.options.indexed) ...[
                          if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16, color: FoodColors.hairline),
                          _optionRow(group, option, primary),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, -4))],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 150),
                      child: problem == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(children: [
                                Icon(Icons.info_outline_rounded, size: 16, color: Theme.of(context).colorScheme.error),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(problem,
                                      style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12.5)),
                                ),
                              ]),
                            ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        onPressed: problem == null ? () => Navigator.of(context).pop(_selection) : null,
                        child: Row(
                          children: [
                            Text(formatRupees(_total), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const Spacer(),
                            const Text('Add item', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _optionRow(AddonGroup group, AddonOption option, Color primary) {
    final selected = _chosen[group.id]?.contains(option.id) ?? false;
    final atLimit = !group.isSingleChoice && (_chosen[group.id]?.length ?? 0) >= group.maxSelect;
    final enabled = option.isAvailable && (selected || !atLimit);

    final Widget indicator = group.isSingleChoice
        ? AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: selected ? primary : FoodColors.faint, width: selected ? 7 : 1.6),
            ),
          )
        : AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: selected ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: selected ? primary : FoodColors.faint, width: 1.6),
            ),
            child: selected ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
          );

    return InkWell(
      onTap: enabled ? () => _toggle(group, option) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: Row(
            children: [
              FoodTypeMark(option.foodType, size: 13),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.isAvailable ? option.name : '${option.name} (unavailable)',
                  style: TextStyle(
                    fontSize: 14.5,
                    color: FoodColors.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (option.price > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text('+ ${formatRupees(option.price)}',
                      style: const TextStyle(fontSize: 13.5, color: FoodColors.muted, fontWeight: FontWeight.w600)),
                ),
              indicator,
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.required});

  final bool required;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: required ? const Color(0xFFFFEDE5) : const Color(0xFFEDEDF1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          required ? 'Required' : 'Optional',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: required ? const Color(0xFFC2410C) : FoodColors.muted,
          ),
        ),
      );
}
