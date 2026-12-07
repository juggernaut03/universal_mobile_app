// lib/presentation/features/account/food_account_screen.dart
//
// Account screen for food-only tenants (FoodFeature.isFoodOnly). The retail
// AccountScreen is built around grocery features (side drawer with Shop by
// Category, grocery cart, saved list, quick reorder, savings), none of which
// exist for a restaurant brand, so food tenants get this screen on /account
// instead. Retail tenants never see it; see app_router.dart.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_module/food_module.dart' show FoodBottomNav, FoodTab;
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/branding/app_branding.dart';
import '../../../core/result/result.dart';
import '../../../di/auth_providers.dart';
import '../../providers/app_shell_providers.dart';
import '../../providers/auth_providers.dart';
import '../../providers/outlet_provider.dart';
import '../../widgets/confirmation_dialog.dart';

const _background = Color(0xFFF5F5F7);
const _ink = Color(0xFF16161A);
const _muted = Color(0xFF6E6E78);
const _hairline = Color(0xFFECECF0);

class FoodAccountScreen extends ConsumerStatefulWidget {
  const FoodAccountScreen({super.key});

  @override
  ConsumerState<FoodAccountScreen> createState() => _FoodAccountScreenState();
}

class _FoodAccountScreenState extends ConsumerState<FoodAccountScreen> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _requireLogin();
  }

  Future<void> _requireLogin() async {
    bool signedIn;
    try {
      signedIn = await ref.read(authRepositoryProvider).isSignedIn();
    } catch (_) {
      signedIn = false;
    }
    if (!mounted) return;
    if (!signedIn) {
      context.pushReplacement('/auth/login?redirectRoute=/account');
      return;
    }
    setState(() => _checking = false);
  }

  Future<void> _signOut() async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out?',
      icon: Icons.logout,
      iconColor: Theme.of(context).colorScheme.primary,
      confirmLabel: 'Sign Out',
      confirmColor: Theme.of(context).colorScheme.primary,
    );
    if (confirmed != true || !mounted) return;
    await ref.read(logoutProvider)();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You have been signed out'), backgroundColor: Colors.green),
    );
    context.go('/food');
  }

  Future<void> _deleteAccount() async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete Account',
      message: 'Are you sure you want to delete your account? This action cannot be undone and you will be signed out.',
      confirmLabel: 'Delete Account',
    );
    if (confirmed != true || !mounted) return;
    final result = await ref.read(deleteAccountProvider)();
    if (!mounted) return;
    switch (result) {
      case Ok<void>():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your account has been deleted'), backgroundColor: Colors.green),
        );
        context.go('/food');
      case Err<void>(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.userMessage), backgroundColor: Colors.red),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/food');
      },
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _background,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          titleSpacing: 20,
          title: const Text('Account', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        ),
        bottomNavigationBar: const FoodBottomNav(current: FoodTab.account),
        body: _checking
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  _ProfileCard(primary: primary),
                  const SizedBox(height: 20),
                  _Section(title: 'Your orders', children: [
                    _Tile(icon: Icons.receipt_long_rounded, title: 'My Orders', onTap: () => context.push('/my-orders')),
                    _Tile(icon: Icons.location_on_rounded, title: 'My Addresses', onTap: () => context.push('/address-book')),
                    _Tile(
                      icon: Icons.storefront_rounded,
                      title: 'Change Location / Outlet',
                      onTap: () => context.push('/location-change'),
                    ),
                  ]),
                  _Section(title: 'Profile', children: [
                    _Tile(icon: Icons.person_rounded, title: 'My Profile', onTap: () => context.push('/profile')),
                  ]),
                  _Section(title: 'Help & information', children: [
                    _Tile(icon: Icons.support_agent_rounded, title: 'Help & Support', onTap: () => context.push('/help-support')),
                    _Tile(icon: Icons.quiz_rounded, title: 'FAQs', onTap: () => context.push('/faq')),
                    _Tile(icon: Icons.description_rounded, title: 'Refund, Terms & Policies', onTap: () => context.push('/refund')),
                    _Tile(icon: Icons.info_rounded, title: 'About Us', onTap: () => context.push('/about-us')),
                    _Tile(icon: Icons.store_rounded, title: 'Outlet Information', onTap: () => context.push('/store-info')),
                  ]),
                  _Section(title: '', children: [
                    _Tile(icon: Icons.logout_rounded, title: 'Sign Out', onTap: _signOut),
                    _Tile(icon: Icons.delete_outline_rounded, title: 'Delete Account', danger: true, onTap: _deleteAccount),
                  ]),
                  const _Version(),
                ],
              ),
      ),
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.primary});

  final Color primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(userDisplayNameProvider).valueOrNull ?? '';
    final outlet = ref.watch(selectedOutletProvider).valueOrNull;
    final brand = AppBranding.instance.appName;
    final area = outlet == null
        ? null
        : (outlet.name.startsWith('$brand - ') ? outlet.name.substring(brand.length + 3) : outlet.name);
    final deep = Color.lerp(primary, Colors.black, 0.25)!;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [primary, deep]),
        boxShadow: [BoxShadow(color: primary.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              name.isEmpty ? '' : name.trim()[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Hello' : 'Hi, $name',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.location_on_rounded, color: Colors.white, size: 15),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      area == null ? 'No outlet selected' : 'Ordering from $area',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
                child: Text(title.toUpperCase(),
                    style: const TextStyle(fontSize: 12, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: _muted)),
              ),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 4))],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, child) in children.indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 60, color: _hairline),
                    child,
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.onTap, this.danger = false});

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final accent = danger ? const Color(0xFFC62828) : Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 19, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: danger ? accent : _ink)),
            ),
            if (!danger) const Icon(Icons.chevron_right_rounded, color: Color(0xFFB5B5BE)),
          ],
        ),
      ),
    );
  }
}

class _Version extends StatelessWidget {
  const _Version();

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          if (info == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Center(
              child: Text(
                info.buildNumber.isEmpty ? 'Version ${info.version}' : 'Version ${info.version} (${info.buildNumber})',
                style: const TextStyle(color: _muted, fontSize: 12.5),
              ),
            ),
          );
        },
      );
}
