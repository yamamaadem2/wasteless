import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_theme.dart';
import '../../widgets/item_image_thumbnail.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_order_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../providers/donation_provider.dart';
import 'business_history_detail.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/image_upload_field.dart';
import '../../widgets/business/forecast_accuracy_settings_section.dart';

class BusinessSettings extends StatefulWidget {
  const BusinessSettings({super.key});

  @override
  State<BusinessSettings> createState() => _BusinessSettingsState();
}

class _BusinessSettingsState extends State<BusinessSettings> {
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationPref();
  }

  Future<void> _loadNotificationPref() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    });
  }

  Future<void> _setNotificationPref(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
    setState(() => _notificationsEnabled = value);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    final businessName = user?.businessName ?? 'Business';
    final businessType = user?.businessType ?? '';
    final email = user?.email ?? '';
    final phone = user?.phone ?? '';
    final area = user?.area ?? '';
    final street = user?.street ?? '';
    final building = user?.building ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── Header ────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      OrgLogoAvatar(
                        logoUrl: user?.logoUrl,
                        fallbackIcon: Icons.store_outlined,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        iconColor: Colors.white,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              businessName,
                              style: GoogleFonts.dmSans(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            if (businessType.isNotEmpty)
                              Text(
                                businessType,
                                style: GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.8),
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
          ),

          // ── Settings list ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ACCOUNT INFO
                  _SettingsSection(
                    title: 'ACCOUNT INFO',
                    children: [
                      if (email.isNotEmpty)
                        _InfoTile(icon: Icons.email_outlined, title: 'Email', value: email),
                      if (phone.isNotEmpty)
                        _InfoTile(icon: Icons.phone_outlined, title: 'Phone', value: phone),
                      if (area.isNotEmpty)
                        _InfoTile(icon: Icons.location_on_outlined, title: 'Area', value: area),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // ACCOUNT
                  _SettingsSection(
                    title: 'ACCOUNT',
                    children: [
                      _SettingsTile(
                        icon: Icons.person_outline,
                        title: 'Edit Profile',
                        onTap: () => _showEditProfileDialog(
                          context,
                          authProvider,
                          businessName: businessName,
                          phone: phone,
                          area: area,
                          street: street,
                          building: building,
                          logoUrl: user?.logoUrl,
                        ),
                      ),
                      _SettingsTile(
                        icon: Icons.lock_outline,
                        title: 'Change Password',
                        onTap: () => _showChangePasswordDialog(context, authProvider),
                      ),
                      _SettingsTile(
                        icon: Icons.restaurant_menu_outlined,
                        title: 'Item Catalog',
                        onTap: () => context.push('/business/menu-items'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // PREFERENCES
                  _SettingsSection(
                    title: 'PREFERENCES',
                    children: [
                      _SettingsTile(
                        icon: Icons.notifications_outlined,
                        title: 'Notifications',
                        trailing: Switch(
                          value: _notificationsEnabled,
                          onChanged: _setNotificationPref,
                          activeColor: Colors.white,
                          activeTrackColor: AppColors.primary,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: AppColors.disabled,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  ForecastAccuracySettingsSection(businessId: user?.id ?? ''),
                  const SizedBox(height: 28),

                  // HISTORY — same card structure as ACCOUNT INFO
                  _HistorySection(businessId: user?.id ?? ''),
                  const SizedBox(height: 28),

                  // LEGAL
                  _SettingsSection(
                    title: 'LEGAL',
                    children: [
                      _SettingsTile(
                        icon: Icons.description_outlined,
                        title: 'Terms & Conditions',
                        onTap: () => _showInfoDialog(
                          context,
                          title: 'Terms & Conditions',
                          content:
                              'By using Wasteless, you agree to list only genuine surplus food items, '
                              'maintain accurate quantity and pricing information, and comply with all '
                              'applicable food safety and donation regulations in Jordan.',
                        ),
                      ),
                      _SettingsTile(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy Policy',
                        onTap: () => _showInfoDialog(
                          context,
                          title: 'Privacy Policy',
                          content:
                              'Wasteless collects your business information solely to facilitate '
                              'surplus food listings and donations. Your data is stored securely '
                              'and is never sold to third parties. You may request deletion of '
                              'your account and data at any time.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // ACCOUNT ACTIONS
                  _SettingsSection(
                    title: 'ACCOUNT ACTIONS',
                    children: [
                      _SettingsTile(
                        icon: Icons.logout_outlined,
                        title: 'Logout',
                        titleColor: AppColors.error,
                        iconColor: AppColors.error,
                        iconBgColor: AppColors.error.withValues(alpha: 0.08),
                        onTap: () => _confirmLogout(context, authProvider),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Dialogs ──────────────────────────────────────────────────────────────

  void _showEditProfileDialog(
    BuildContext context,
    AuthProvider authProvider, {
    required String businessName,
    required String phone,
    required String area,
    required String street,
    required String building,
    String? logoUrl,
  }) {
    final nameCtrl = TextEditingController(text: businessName);
    final phoneCtrl = TextEditingController(
      text: phone.startsWith('+962') ? phone.substring(4) : phone,
    );
    final areaCtrl = TextEditingController(text: area);
    final streetCtrl = TextEditingController(text: street);
    final buildingCtrl = TextEditingController(text: building);
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    PickedImageData? pickedLogo;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AppDialog(
          titleText: 'Edit Profile',
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                  Text(
                    'EDIT LOGO',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: pickedLogo != null && !pickedLogo!.isSvg
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.memory(
                              pickedLogo!.bytes,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          )
                        : OrgLogoAvatar(
                            logoUrl: logoUrl,
                            fallbackIcon: Icons.store_outlined,
                            size: 72,
                            backgroundColor: AppColors.inputFill,
                            iconColor: AppColors.primary,
                          ),
                  ),
                  const SizedBox(height: 12),
                  ImageUploadField(
                    label: 'Company Logo',
                    allowSvg: true,
                    previewHeight: 100,
                    value: pickedLogo,
                    onChanged: (picked) => setDialogState(() => pickedLogo = picked),
                  ),
                  const SizedBox(height: 20),
                  _DialogField(
                    controller: nameCtrl,
                    label: 'Business Name',
                    icon: Icons.store_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  _DialogField(
                    controller: phoneCtrl,
                    label: 'Phone (without +962)',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Required';
                      if (v.length < 9) return 'Enter a valid phone number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _DialogField(
                    controller: areaCtrl,
                    label: 'Area',
                    icon: Icons.location_on_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  _DialogField(
                    controller: streetCtrl,
                    label: 'Street Name',
                    icon: Icons.edit_road_outlined,
                  ),
                  const SizedBox(height: 12),
                  _DialogField(
                    controller: buildingCtrl,
                    label: 'Building Number',
                    icon: Icons.home_outlined,
                  ),
                ],
              ),
          ),
          actions: AppDialogActions(
            onCancel: saving ? null : () => Navigator.of(ctx).pop(),
            actionButtons: [
              AppDialogActionButton(
                label: 'Save',
                isLoading: saving,
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => saving = true);

                        if (pickedLogo != null) {
                          final logoResult = await authProvider.updateBusinessLogo(
                            bytes: pickedLogo!.bytes,
                            mimeType: pickedLogo!.mimeType,
                          );
                          if (logoResult['success'] != true) {
                            if (ctx.mounted) {
                              setDialogState(() => saving = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(logoResult['error'] ?? 'Failed to update logo'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                            return;
                          }
                        }

                        final result = await authProvider.updateBusinessProfile(
                          businessName: nameCtrl.text.trim(),
                          phoneNumber: phoneCtrl.text.trim(),
                          area: areaCtrl.text.trim(),
                          streetName: streetCtrl.text.trim(),
                          buildingNumber: buildingCtrl.text.trim(),
                        );

                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                result['success'] == true
                                    ? 'Profile updated successfully'
                                    : (result['error'] ?? 'Update failed'),
                              ),
                              backgroundColor: result['success'] == true
                                  ? AppColors.primary
                                  : AppColors.error,
                            ),
                          );
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, AuthProvider authProvider) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    bool showCurrent = false;
    bool showNew = false;
    bool showConfirm = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AppDialog(
          titleText: 'Change Password',
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DialogField(
                    controller: currentCtrl,
                    label: 'Current Password',
                    icon: Icons.lock_outline,
                    obscureText: !showCurrent,
                    suffixIcon: IconButton(
                      icon: Icon(showCurrent ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                      onPressed: () => setDialogState(() => showCurrent = !showCurrent),
                    ),
                    validator: (v) => (v == null || v.isEmpty) ? 'Enter current password' : null,
                  ),
                  const SizedBox(height: 12),
                  _DialogField(
                    controller: newCtrl,
                    label: 'New Password',
                    icon: Icons.lock_reset_outlined,
                    obscureText: !showNew,
                    suffixIcon: IconButton(
                      icon: Icon(showNew ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                      onPressed: () => setDialogState(() => showNew = !showNew),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Enter new password';
                      if (v.length < 6) return 'Minimum 6 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _DialogField(
                    controller: confirmCtrl,
                    label: 'Confirm New Password',
                    icon: Icons.check_circle_outline,
                    obscureText: !showConfirm,
                    suffixIcon: IconButton(
                      icon: Icon(showConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                      onPressed: () => setDialogState(() => showConfirm = !showConfirm),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Confirm your new password';
                      if (v != newCtrl.text) return 'Passwords do not match';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: AppDialogActions(
            onCancel: saving ? null : () => Navigator.of(ctx).pop(),
            actionButtons: [
              AppDialogActionButton(
                label: 'Update',
                isLoading: saving,
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => saving = true);

                        final result = await authProvider.changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );

                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                result['success'] == true
                                    ? 'Password changed successfully'
                                    : (result['error'] ?? 'Failed to change password'),
                              ),
                              backgroundColor: result['success'] == true
                                  ? AppColors.primary
                                  : AppColors.error,
                            ),
                          );
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInfoDialog(BuildContext context, {required String title, required String content}) {
    showAppInfoDialog(context, title: title, content: content);
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider) {
    showAppConfirmDialog(
      context,
      title: 'Logout',
      message: 'Are you sure you want to log out?',
      confirmLabel: 'Logout',
      onConfirm: () async {
        await authProvider.logout();
        if (context.mounted) context.go('/login');
      },
    );
  }
}

// ── Reusable dialog field ─────────────────────────────────────────────────────

class _DialogField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final bool obscureText;
  final Widget? suffixIcon;

  const _DialogField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.obscureText = false,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      validator: validator,
      scrollPadding: EdgeInsets.zero,
      style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.dmSans(fontSize: 13, color: AppColors.textSecondary),
        prefixIcon: Icon(icon, size: 18, color: AppColors.primary),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.inputBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
    );
  }
}

// ── Section / tile widgets ────────────────────────────────────────────────────

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final visible = children.where((c) => c is! SizedBox).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: children
                .asMap()
                .entries
                .map((e) => Column(
                      children: [
                        e.value,
                        if (e.key < children.length - 1)
                          const Divider(
                            height: 1,
                            indent: 56,
                            endIndent: 16,
                            color: AppColors.border,
                          ),
                      ],
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoTile({required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.dmSans(fontSize: 11, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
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

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? titleColor;
  final Color? iconColor;
  final Color? iconBgColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.titleColor,
    this.iconColor,
    this.iconBgColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: iconBgColor ?? AppColors.inputFill,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor ?? AppColors.primary, size: 18),
      ),
      title: Text(
        title,
        style: GoogleFonts.dmSans(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: titleColor ?? AppColors.textPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textSecondary),
            )
          : null,
      trailing: trailing ??
          (onTap != null
              ? const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20)
              : null),
      onTap: onTap,
    );
  }
}


// ── History section (matches ACCOUNT INFO: one white card, three rows + chevron) ─

class _HistorySection extends StatefulWidget {
  final String businessId;
  const _HistorySection({required this.businessId});

  @override
  State<_HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<_HistorySection> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureLoaded());
  }

  void _ensureLoaded() {
    if (_loaded || !mounted || widget.businessId.isEmpty) return;
    _loaded = true;
    context.read<BusinessOrderProvider>().streamBusinessOrders(widget.businessId);
    context.read<SurplusItemProvider>().streamBusinessSurplusItems(widget.businessId);
    context.read<DonationProvider>().streamBusinessDonations(widget.businessId);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.businessId.isEmpty) return const SizedBox.shrink();

    context.watch<BusinessOrderProvider>();
    context.watch<SurplusItemProvider>();
    context.watch<DonationProvider>();

    return _SettingsSection(
      title: 'HISTORY',
      children: [
        _HistoryNavRow(
          icon: Icons.sell_outlined,
          label: 'Listings',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BusinessHistoryDetailScreen(
                businessId: widget.businessId,
                category: HistoryCategory.listingsForSale,
              ),
            ),
          ),
        ),
        _HistoryNavRow(
          icon: Icons.receipt_long_outlined,
          label: 'Orders',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BusinessHistoryDetailScreen(
                businessId: widget.businessId,
                category: HistoryCategory.orders,
              ),
            ),
          ),
        ),
        _HistoryNavRow(
          icon: Icons.volunteer_activism_outlined,
          label: 'Donations',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => BusinessHistoryDetailScreen(
                businessId: widget.businessId,
                category: HistoryCategory.donations,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Account Info layout + trailing chevron (like [ _SettingsTile ] navigation).
class _HistoryNavRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HistoryNavRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primary, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}
