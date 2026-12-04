import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_theme.dart';
import '../../config/indian_mobile.dart';
import '../../models/cafe_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/queue_provider.dart';
import '../../providers/providers.dart';
import '../auth/widgets/otp_code_step.dart';
import '../widgets/shared.dart';
import 'widgets/profile_skeleton.dart';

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
          loading: () => const ProfileSkeleton(),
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

  /// True while the delete account request runs, so the row cannot be tapped twice.
  bool _deletingAccount = false;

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
          // Older entries may hold +91, spaces or an 11-digit typo; the field shows the 10 digits.
          initialValue: IndianMobile.localDigits(widget.profile.phone ?? ''),
          keyboardType: TextInputType.number,
          inputFormatters: IndianMobile.inputFormatters,
          prefixText: IndianMobile.prefix,
          hintText: '98765 43210',
          validator: IndianMobile.validateContact,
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
    // A normal sign-out also stops push alerts to this phone and ends the session on every phone.
    if (confirmed == true) await ref.read(authProvider.notifier).logout(cleanupPushDevice: true, endServerSession: true);
  }

  /// Sends a code to the owner's mobile, asks for it, deletes the account, then signs out locally.
  Future<void> _deleteAccount() async {
    final api = ref.read(apiServiceProvider);
    setState(() => _deletingAccount = true);
    try {
      try {
        await api.sendAccountDeletionCode();
      } catch (e) {
        // 429: a code was sent less than a minute ago and still works.
        if (readRetryAfterSeconds(e) == null) rethrow;
      }
      if (!mounted) return;
      // No spinner on the row while the owner types the code.
      setState(() => _deletingAccount = false);
      final otp = await showDialog<String>(
        context: context,
        builder: (_) => const _DeleteAccountDialog(),
      );
      if (otp == null || !mounted) return;

      setState(() => _deletingAccount = true);
      await api.deleteAccount(otp: otp);
      if (!mounted) return;
      // The account no longer exists, so do not make a remote push-token revoke
      // request with the deleted JWT. Local auth state is cleared immediately.
      await ref.read(authProvider.notifier).logout(cleanupPushDevice: false);
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.error(context, readAuthErrorMessage(e, 'Could not delete account. Please try again.'));
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _hero(profile)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _sectionHeader(Icons.storefront_outlined, 'Cafe Information'),
              const SizedBox(height: 8),
              _detailsCard(profile),
              const SizedBox(height: 16),
              _sectionHeader(Icons.manage_accounts_outlined, 'Account'),
              const SizedBox(height: 8),
              _accountCard(),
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
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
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
            // Same header height as the Dashboard tab, so switching tabs does not jump.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppTheme.tabHeaderMinHeight),
              child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Profile', style: AppTheme.serif(22, color: Colors.white)),
                  const SizedBox(height: 16),

                  // Compact header: logo on the left, name and badges beside it, so the
                  // cafe details below start higher on the screen.
                  Row(children: [
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        // Golden gradient ring
                        Container(
                          width: 78, height: 78,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFEDB66F), Color(0xFFD08A3F), Color(0xFFF2BE7C)],
                            ),
                          ),
                        ),
                        // Dark gap between ring and avatar
                        Container(
                          width: 72, height: 72,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1C110B),
                          ),
                        ),
                        _LogoAvatar(
                          logoUrl: profile.logoUrl,
                          name: profile.name,
                          uploading: _uploading,
                          size: 66,
                        ),
                        // Camera button: change or remove the logo
                        if (!_uploading)
                          Positioned(
                            bottom: -2, right: -2,
                            child: GestureDetector(
                              onTap: _showLogoOptions,
                              child: Container(
                                width: 28, height: 28,
                                decoration: BoxDecoration(
                                  color: AppTheme.amber,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFF22150E), width: 2.5),
                                ),
                                child: const Icon(Icons.camera_alt_rounded,
                                    color: Colors.white, size: 13),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          profile.name,
                          style: AppTheme.serif(22, color: Colors.white, height: 1.15),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        // Verified + plan badges, same height, wrap on narrow screens
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                width: 14, height: 14,
                                decoration: const BoxDecoration(
                                  color: AppTheme.amber, shape: BoxShape.circle),
                                child: const Icon(Icons.check_rounded, color: Colors.white, size: 10),
                              ),
                              const SizedBox(width: 5),
                              Text('Verified',
                                  style: AppTheme.sans(12,
                                      color: Colors.white.withValues(alpha: 0.85),
                                      weight: FontWeight.w600)),
                            ]),
                          ),
                          _heroPlanBadge(profile.plan),
                        ]),
                      ]),
                    ),
                  ]),
                ],
              ),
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        gradient: isPro
            ? const LinearGradient(
                colors: [Color(0xFFD08A3F), Color(0xFFD08A3F)])
            : null,
        color: isPro ? null : Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPro
              ? const Color(0xFFEDB66F)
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
            style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 5),
        Text(
          isPro ? 'Pro Plan' : 'Free Plan',
          style: AppTheme.sans(12, color: Colors.white, weight: FontWeight.w600),
        ),
      ]),
    );
  }

  // ── Details card ─────────────────────────────────────────────────────────

  /// Small section label above a card (kept short so the whole page fits on most phones).
  Widget _sectionHeader(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Row(children: [
        Icon(icon, size: 16, color: AppTheme.brown),
        const SizedBox(width: 6),
        Text(title, style: AppTheme.sans(13, color: AppTheme.brownDark, weight: FontWeight.w700)),
      ]),
    );
  }

  Widget _detailsCard(CafeProfile profile) {
    return _card(Column(children: [
      _editableRow(
        icon: Icons.storefront_outlined, iconColor: AppTheme.brown, iconBg: AppTheme.creamShade,
        label: 'Cafe Name', value: profile.name, onEdit: _uploading ? null : _editName,
      ),
      _divider(),
      _editableRow(
        icon: Icons.phone_outlined, iconColor: AppTheme.success, iconBg: const Color(0xFFE3F1E7),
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
      _accountRow(
        icon: Icons.settings_outlined,
        label: 'Settings',
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        onTap: () => context.push('/settings'),
      ),
      _divider(),
      _accountRow(icon: Icons.logout_outlined, label: 'Sign Out', danger: true, onTap: _logout),
      _divider(),
      // Last row, so it is not tapped by mistake.
      _accountRow(
        icon: Icons.delete_forever_outlined,
        label: 'Delete Account',
        danger: true,
        busy: _deletingAccount,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
        onTap: _deletingAccount ? null : _deleteAccount,
      ),
    ]));
  }

  /// One tappable account row; [danger] rows are red, [busy] shows a spinner in place of the icon.
  Widget _accountRow({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool danger = false,
    bool busy = false,
    BorderRadius borderRadius = BorderRadius.zero,
  }) {
    final color = danger ? AppTheme.error : AppTheme.brown;
    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: danger ? 0.08 : 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: busy
                ? Padding(
                    padding: const EdgeInsets.all(11),
                    child: CircularProgressIndicator(strokeWidth: 2, color: color),
                  )
                : Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: AppTheme.sans(15, color: danger ? AppTheme.error : AppTheme.brownDark, weight: FontWeight.w600)),
          ),
          Icon(Icons.chevron_right_rounded,
              color: danger ? AppTheme.error : AppTheme.brownDark.withValues(alpha: 0.3), size: 20),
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
        border: Border.all(color: const Color(0xFFEAD9C4)),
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
      child: Divider(height: 1, color: Color(0xFFF4E7D8)));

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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
          const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFCDBBAA)),
        ]),
      ),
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
  final double size;

  const _LogoAvatar({this.logoUrl, required this.name, required this.uploading, this.size = 104});

  Widget _initial() => CircleAvatar(
        radius: size / 2,
        backgroundColor: AppTheme.brown,
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: TextStyle(
              color: Colors.white, fontSize: size * 0.37, fontWeight: FontWeight.w800),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (uploading) {
      return Container(
        width: size, height: size,
        decoration: const BoxDecoration(color: AppTheme.creamShade, shape: BoxShape.circle),
        child: Center(child: BrandedLoader(size: size * 0.4)),
      );
    }
    if (logoUrl != null) {
      return ClipOval(
        child: Image.network(
          logoUrl!,
          width: size,
          height: size,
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
    color: Color(0xFFF4E7D8),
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
  final List<TextInputFormatter>? inputFormatters;
  final String? prefixText;

  /// Checked before saving; its message shows under the field and nothing is sent.
  final String? Function(String value)? validator;

  const _EditFieldSheet({
    required this.title,
    required this.initialValue,
    required this.onSave,
    this.keyboardType,
    this.maxLength,
    this.maxLines = 1,
    this.hintText,
    this.inputFormatters,
    this.prefixText,
    this.validator,
  });

  @override
  State<_EditFieldSheet> createState() => _EditFieldSheetState();
}

class _EditFieldSheetState extends State<_EditFieldSheet> {
  late final TextEditingController _ctrl;
  bool _saving = false;
  String? _error;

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
    final error = widget.validator?.call(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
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
            inputFormatters: widget.inputFormatters,
            maxLength: widget.maxLength,
            maxLines: widget.maxLines,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            style: AppTheme.sans(15, color: AppTheme.brownDark),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppTheme.creamShade,
              hintText: widget.hintText,
              errorText: _error,
              prefixText: widget.prefixText,
              prefixStyle: AppTheme.sans(15, weight: FontWeight.w700, color: AppTheme.brown),
              hintStyle: AppTheme.sans(14,
                  color: AppTheme.brownDark.withValues(alpha: 0.35)),
              counterStyle: AppTheme.sans(11,
                  color: AppTheme.brownDark.withValues(alpha: 0.4)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFEAD9C4)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFEAD9C4)),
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

/// Asks for the code sent to the owner's mobile before the account is deleted for good.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete account?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('This permanently deletes your cafe account, queue history and customer data. This cannot be undone.'),
          const SizedBox(height: 12),
          const Text('Enter the 6-digit code sent to your mobile number.'),
          const SizedBox(height: 12),
          TextField(
            controller: _codeController,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Verification code',
              prefixIcon: Icon(Icons.sms_outlined),
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          Text('The queue must be closed before deletion.', style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () {
            if (_codeController.text.length != 6) return;
            Navigator.pop(context, _codeController.text);
          },
          child: const Text('Delete permanently'),
        ),
      ],
    );
  }
}
