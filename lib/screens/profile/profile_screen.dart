import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_theme.dart';
import '../../models/cafe_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../../providers/providers.dart';
import '../widgets/shared.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.cream,
        body: profileAsync.when(
          loading: () => const BrandedLoadingPanel(
            message: 'Loading profile...',
            subtitle: 'Fetching cafe details',
          ),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (profile) => _ProfileBody(profile: profile),
        ),
        bottomNavigationBar: BottomNav(currentIndex: 3),
      ),
    );
  }
}

// ── Body ─────────────────────────────────────────────────────────────────────

class _ProfileBody extends ConsumerStatefulWidget {
  final CafeProfile profile;
  const _ProfileBody({required this.profile});

  @override
  ConsumerState<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends ConsumerState<_ProfileBody> {
  bool _uploading = false;

  // ── Actions ───────────────────────────────────────────────────────────────

  void _showLogoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _LogoOptionsSheet(
        hasLogo:   widget.profile.logoUrl != null,
        onGallery: () async {
          Navigator.of(sheetCtx).pop();
          await Future.delayed(const Duration(milliseconds: 300));
          if (mounted) _pickLogo(ImageSource.gallery);
        },
        onCamera: () async {
          Navigator.of(sheetCtx).pop();
          await Future.delayed(const Duration(milliseconds: 300));
          if (mounted) _pickLogo(ImageSource.camera);
        },
        onRemove: widget.profile.logoUrl != null
            ? () async {
                Navigator.of(sheetCtx).pop();
                await Future.delayed(const Duration(milliseconds: 200));
                if (mounted) _deleteLogo();
              }
            : null,
      ),
    );
  }

  Future<void> _pickLogo(ImageSource source) async {
    final picker = ImagePicker();
    final image  = await picker.pickImage(
        source: source, imageQuality: 85, maxWidth: 512, maxHeight: 512);
    if (image == null) return;
    setState(() => _uploading = true);
    try {
      await ref.read(apiServiceProvider).uploadLogo(image);
      PaintingBinding.instance.imageCache.clear();
      ref.invalidate(profileProvider);
      if (!mounted) return;
      AppSnackBar.success(context, 'Logo updated successfully');
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Upload failed. Please try again.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _deleteLogo() async {
    setState(() => _uploading = true);
    try {
      await ref.read(apiServiceProvider).deleteLogo();
      PaintingBinding.instance.imageCache.clear();
      ref.invalidate(profileProvider);
      if (!mounted) return;
      AppSnackBar.success(context, 'Logo removed');
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Failed to remove logo. Please try again.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _editName() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _EditFieldSheet(
          title: 'Edit Cafe Name',
          initialValue: widget.profile.name,
          maxLength: 150,
          onSave: (value) async {
            try {
              await ref.read(apiServiceProvider).updateProfile(name: value);
              ref.invalidate(profileProvider);
              if (mounted) AppSnackBar.success(context, 'Cafe name updated');
            } catch (_) {
              if (mounted) AppSnackBar.error(context, 'Update failed. Please try again.');
              rethrow;
            }
          },
        ),
      );

  Future<void> _editPhone() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _EditFieldSheet(
          title: 'Edit Phone Number',
          initialValue: widget.profile.phone ?? '',
          keyboardType: TextInputType.phone,
          hintText: '+91 98765 43210',
          onSave: (value) async {
            try {
              await ref.read(apiServiceProvider).updateProfile(phone: value);
              ref.invalidate(profileProvider);
              if (mounted) AppSnackBar.success(context, value.isEmpty ? 'Phone removed' : 'Phone updated');
            } catch (_) {
              if (mounted) AppSnackBar.error(context, 'Update failed. Please try again.');
              rethrow;
            }
          },
        ),
      );

  Future<void> _editAddress() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _EditFieldSheet(
          title: 'Edit Address',
          initialValue: widget.profile.address ?? '',
          keyboardType: TextInputType.multiline,
          maxLines: 3,
          maxLength: 500,
          hintText: '123 Main St, City',
          onSave: (value) async {
            try {
              await ref.read(apiServiceProvider).updateProfile(address: value);
              ref.invalidate(profileProvider);
              if (mounted) AppSnackBar.success(context, value.isEmpty ? 'Address removed' : 'Address updated');
            } catch (_) {
              if (mounted) AppSnackBar.error(context, 'Update failed. Please try again.');
              rethrow;
            }
          },
        ),
      );

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppTheme.brown,
                side: const BorderSide(color: AppTheme.brown), minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) await ref.read(authProvider.notifier).logout();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _hero(profile)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _sectionHeader(Icons.storefront_outlined, 'Cafe Information'),
              const SizedBox(height: 10),
              _detailsCard(profile),
              const SizedBox(height: 24),
              _sectionHeader(Icons.manage_accounts_outlined, 'Account'),
              const SizedBox(height: 10),
              _accountCard(),
              const SizedBox(height: 16),
            ]),
          ),
        ),
      ],
    );
  }

  // ── Hero ─────────────────────────────────────────────────────────────────

  Widget _hero(CafeProfile profile) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D0503), Color(0xFF2A1208), Color(0xFF5C3520), Color(0xFF7B5A3E)],
          stops: [0.0, 0.25, 0.7, 1.0],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(44)),
      ),
      child: Stack(
        children: [
          // Decorative depth orbs
          Positioned(
            top: -60, right: -50,
            child: Container(
              width: 240, height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.025),
              ),
            ),
          ),
          Positioned(
            bottom: 10, left: -70,
            child: Container(
              width: 200, height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.amber.withValues(alpha: 0.07),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Title — left aligned
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Profile',
                        style: AppTheme.serif(22, color: Colors.white)),
                  ),
                  const SizedBox(height: 28),

                  // Avatar with golden ring + camera button
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Golden gradient ring
                      Container(
                        width: 118, height: 118,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFBD5A), Color(0xFFD4870A), Color(0xFFE8C07A)],
                          ),
                        ),
                      ),
                      // Dark gap between ring and avatar
                      Container(
                        width: 110, height: 110,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF1A0805),
                        ),
                      ),
                      // Avatar
                      _LogoAvatar(
                        logoUrl: profile.logoUrl,
                        name: profile.name,
                        uploading: _uploading,
                      ),
                      // Camera button
                      if (!_uploading)
                        Positioned(
                          bottom: 2, right: 2,
                          child: GestureDetector(
                            onTap: _showLogoOptions,
                            child: Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(
                                color: AppTheme.amber,
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFF0D0503), width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.amber.withValues(alpha: 0.55),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.camera_alt_rounded,
                                  color: Colors.white, size: 15),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Cafe name — centered
                  Text(
                    profile.name,
                    style: AppTheme.serif(26, color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),

                  // Verified pill + plan badge in one row
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: 15, height: 15,
                            decoration: const BoxDecoration(
                              color: AppTheme.amber, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded, color: Colors.white, size: 10),
                          ),
                          const SizedBox(width: 5),
                          Text('Verified',
                              style: AppTheme.sans(12,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  weight: FontWeight.w500)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      _heroPlanBadge(profile.plan),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroPlanBadge(String plan) {
    final isPro = plan == 'pro';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        gradient: isPro
            ? const LinearGradient(
                colors: [Color(0xFFD4870A), Color(0xFFE8A045)])
            : null,
        color: isPro ? null : Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPro
              ? const Color(0xFFFFBD5A)
              : Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
        boxShadow: isPro
            ? [
                BoxShadow(
                  color: AppTheme.amber.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                )
              ]
            : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(isPro ? '⭐' : '👑',
            style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 6),
        Text(
          isPro ? 'Pro Plan' : 'Free Plan',
          style: AppTheme.sans(13, color: Colors.white, weight: FontWeight.w600),
        ),
      ]),
    );
  }

  Widget _darkButton(IconData icon, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _planBadge(String plan) {
    final isPro = plan == 'pro';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: isPro ? AppTheme.amber : AppTheme.brown,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brown.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(isPro ? '⭐' : '👑', style: const TextStyle(fontSize: 15)),
        const SizedBox(width: 7),
        Text(isPro ? 'Pro Plan' : 'Free Plan',
            style: AppTheme.sans(14, color: Colors.white, weight: FontWeight.w700)),
      ]),
    );
  }

  // ── Details card ─────────────────────────────────────────────────────────

  Widget _sectionHeader(IconData icon, String title) {
    return Row(children: [
      Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppTheme.creamShade,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppTheme.brown),
      ),
      const SizedBox(width: 10),
      Text(title, style: AppTheme.serif(16, color: AppTheme.brownDark)),
    ]);
  }

  Widget _sectionTitle(String title) =>
      Text(title, style: AppTheme.serif(16, color: AppTheme.brownDark));

  Widget _detailsCard(CafeProfile profile) {
    return _card(Column(children: [
      _editableRow(
        icon: Icons.storefront_outlined, iconColor: AppTheme.brown, iconBg: AppTheme.creamShade,
        label: 'Cafe Name', value: profile.name, onEdit: _uploading ? null : _editName,
      ),
      _divider(),
      _readOnlyRow(
        icon: Icons.link_outlined, iconColor: const Color(0xFF1565C0), iconBg: const Color(0xFFE8F0FE),
        label: 'Slug', value: profile.slug, mono: true,
      ),
      _divider(),
      _editableRow(
        icon: Icons.phone_outlined, iconColor: AppTheme.success, iconBg: const Color(0xFFEBF5EB),
        label: 'Phone',
        value: (profile.phone?.isNotEmpty == true) ? profile.phone! : 'Add phone number',
        isPlaceholder: profile.phone == null || profile.phone!.isEmpty,
        onEdit: _uploading ? null : _editPhone,
      ),
      _divider(),
      _editableRow(
        icon: Icons.location_on_outlined, iconColor: const Color(0xFFE65100), iconBg: const Color(0xFFFFF3E8),
        label: 'Address',
        value: (profile.address?.isNotEmpty == true) ? profile.address! : 'Add address',
        isPlaceholder: profile.address == null || profile.address!.isEmpty,
        onEdit: _uploading ? null : _editAddress,
        last: true,
      ),
    ]));
  }

  // ── Account ───────────────────────────────────────────────────────────────

  Widget _accountCard() {
    return _card(Column(children: [
      // Settings row
      _accountRow(
        icon: Icons.settings_outlined,
        label: 'Settings',
        subtitle: 'Queue, notifications and more',
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        onTap: () => context.push('/settings'),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Divider(height: 1, color: Color(0xFFF3EBE4)),
      ),
      // Change Password row
      _accountRow(
        icon: Icons.lock_outline_rounded,
        label: 'Change Password',
        subtitle: 'Update your account password',
        onTap: () => context.push('/change-password'),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Divider(height: 1, color: Color(0xFFF3EBE4)),
      ),
      // Sign Out row
      InkWell(
        onTap: _logout,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.logout_outlined, color: AppTheme.error, size: 20),
            ),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Sign Out',
                  style: AppTheme.sans(15, color: AppTheme.error, weight: FontWeight.w600)),
              Text('Sign out from your account',
                  style: AppTheme.sans(11,
                      color: AppTheme.error.withValues(alpha: 0.5),
                      weight: FontWeight.w400)),
            ]),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.error, size: 20),
          ]),
        ),
      ),
    ]));
  }

  Widget _accountRow({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
    BorderRadius borderRadius = BorderRadius.zero,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppTheme.brown.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: AppTheme.brown, size: 20),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: AppTheme.sans(15, color: AppTheme.brownDark, weight: FontWeight.w600)),
            Text(subtitle,
                style: AppTheme.sans(11,
                    color: AppTheme.brownDark.withValues(alpha: 0.45),
                    weight: FontWeight.w400)),
          ]),
          const Spacer(),
          Icon(Icons.chevron_right_rounded,
              color: AppTheme.brownDark.withValues(alpha: 0.3), size: 20),
        ]),
      ),
    );
  }

  // ── Shared card helpers ───────────────────────────────────────────────────

  Widget _card(Widget child) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE0D4)),
        boxShadow: [
          BoxShadow(
              color: AppTheme.brownDark.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: child,
    );
  }

  Widget _divider() => const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, color: Color(0xFFF3EBE4)));

  Widget _editableRow({
    required IconData icon, required Color iconColor, required Color iconBg,
    required String label, required String value,
    VoidCallback? onEdit, bool isPlaceholder = false, bool last = false,
  }) {
    return InkWell(
      onTap: onEdit,
      borderRadius: last
          ? const BorderRadius.vertical(bottom: Radius.circular(18))
          : BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(children: [
          _iconBox(icon, iconColor, iconBg),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: AppTheme.sans(11,
                    color: AppTheme.brownDark.withValues(alpha: 0.45),
                    weight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(value,
                style: isPlaceholder
                    ? AppTheme.sans(13, color: AppTheme.brownDark.withValues(alpha: 0.3))
                    : AppTheme.sans(14, color: AppTheme.brownDark, weight: FontWeight.w600)),
          ])),
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(color: AppTheme.creamShade, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.edit_outlined, size: 15, color: AppTheme.brown),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFCBBFB5)),
        ]),
      ),
    );
  }

  Widget _readOnlyRow({
    required IconData icon, required Color iconColor, required Color iconBg,
    required String label, required String value, bool mono = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(children: [
        _iconBox(icon, iconColor, iconBg),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: AppTheme.sans(11,
                  color: AppTheme.brownDark.withValues(alpha: 0.45),
                  weight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value,
              style: mono
                  ? AppTheme.mono(13, weight: FontWeight.w600, color: AppTheme.brownDark)
                  : AppTheme.sans(14, color: AppTheme.brownDark, weight: FontWeight.w600)),
        ])),
      ]),
    );
  }

  Widget _iconBox(IconData icon, Color color, Color bg) => Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: color, size: 20),
      );
}

// ── Logo Avatar ───────────────────────────────────────────────────────────────

class _LogoAvatar extends StatelessWidget {
  final String? logoUrl;
  final String name;
  final bool uploading;

  const _LogoAvatar({this.logoUrl, required this.name, required this.uploading});

  Widget _initial() => CircleAvatar(
        radius: 52,
        backgroundColor: AppTheme.brown,
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: const TextStyle(
              color: Colors.white, fontSize: 38, fontWeight: FontWeight.w800),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (uploading) {
      return Container(
        width: 104, height: 104,
        decoration: const BoxDecoration(color: AppTheme.creamShade, shape: BoxShape.circle),
        child: const Center(child: BrandedLoader(size: 40)),
      );
    }
    if (logoUrl != null) {
      return ClipOval(
        child: Image.network(
          logoUrl!,
          width: 104,
          height: 104,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _initial(),
        ),
      );
    }
    return _initial();
  }
}

// ── Logo options bottom sheet ──────────────────────────────────────────────────

class _LogoOptionsSheet extends StatelessWidget {
  final bool                  hasLogo;
  final Future<void> Function() onGallery;
  final Future<void> Function() onCamera;
  final Future<void> Function()? onRemove;

  const _LogoOptionsSheet({
    required this.hasLogo,
    required this.onGallery,
    required this.onCamera,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: AppTheme.brownDark.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          _option(
            icon:  Icons.photo_library_outlined,
            label: 'Choose from Gallery',
            onTap: onGallery,
          ),
          _divider(),
          _option(
            icon:  Icons.camera_alt_outlined,
            label: 'Take Photo',
            onTap: onCamera,
          ),

          if (onRemove != null) ...[
            _divider(),
            _option(
              icon:    Icons.delete_outline_rounded,
              label:   'Remove Logo',
              onTap:   onRemove!,
              color:   AppTheme.error,
            ),
          ],

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _option({
    required IconData     icon,
    required String       label,
    required VoidCallback onTap,
    Color color = AppTheme.brownDark,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 16),
          Text(label,
              style: AppTheme.sans(15, color: color, weight: FontWeight.w500)),
        ]),
      ),
    );
  }

  Widget _divider() => const Divider(
    height: 1,
    indent: 64,
    endIndent: 0,
    color: Color(0xFFF0E8E0),
  );
}

// ── Edit field bottom sheet ───────────────────────────────────────────────────

class _EditFieldSheet extends StatefulWidget {
  final String title;
  final String initialValue;
  final Future<void> Function(String) onSave;
  final TextInputType? keyboardType;
  final int? maxLength;
  final int maxLines;
  final String? hintText;

  const _EditFieldSheet({
    required this.title,
    required this.initialValue,
    required this.onSave,
    this.keyboardType,
    this.maxLength,
    this.maxLines = 1,
    this.hintText,
  });

  @override
  State<_EditFieldSheet> createState() => _EditFieldSheetState();
}

class _EditFieldSheetState extends State<_EditFieldSheet> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = _ctrl.text.trim();
    if (value == widget.initialValue) {
      Navigator.pop(context);
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(value);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      // caller already showed snackbar; keep sheet open
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 24) +
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.brownDark.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(widget.title, style: AppTheme.serif(18, color: AppTheme.brownDark)),
          const SizedBox(height: 16),
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: widget.keyboardType,
            maxLength: widget.maxLength,
            maxLines: widget.maxLines,
            style: AppTheme.sans(15, color: AppTheme.brownDark),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppTheme.creamShade,
              hintText: widget.hintText,
              hintStyle: AppTheme.sans(14,
                  color: AppTheme.brownDark.withValues(alpha: 0.35)),
              counterStyle: AppTheme.sans(11,
                  color: AppTheme.brownDark.withValues(alpha: 0.4)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFDED0C4)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFDED0C4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.brown, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.brown,
                    side: const BorderSide(color: AppTheme.brown),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Cancel',
                      style: AppTheme.sans(14,
                          color: AppTheme.brown, weight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.brown,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text('Save',
                          style: AppTheme.sans(14,
                              color: Colors.white,
                              weight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

