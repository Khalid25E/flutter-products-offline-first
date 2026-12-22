import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/currency_dropdown_field.dart';
import '../../views/legal_view.dart';
import '../controllers/settings_controller.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({
    super.key,
    this.isCashierTab = false,
  });

  final bool isCashierTab;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appSettings = controller.appSettings;

    return Scaffold(
      appBar: AppBar(
        title: Text(isCashierTab ? 'tab_invoices_settings'.tr : 'tab_more'.tr),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          children: [
            // Account & Store Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: colorScheme.primary.withValues(
                        alpha: 0.14,
                      ),
                      child: Icon(
                        controller.isOwner
                            ? Icons.storefront_rounded
                            : Icons.badge_outlined,
                        color: colorScheme.primary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.userFullName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          if (controller.userEmail.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              controller.userEmail,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Obx(
                            () => Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _SettingsBadge(
                                  label: controller.displayRole,
                                  color: colorScheme.primary,
                                ),
                                _SettingsBadge(
                                  label:
                                      '${'store_label'.tr}: ${controller.storeNameObs.value}',
                                  color: colorScheme.secondary,
                                ),
                                _SettingsBadge(
                                  label:
                                      '${'currency_label'.tr}: ${controller.currencyObs.value}',
                                  color: AppTheme.warningColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
            _SectionHeader(title: 'management_section'.tr),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.receipt_long_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text('invoices_and_debts_title'.tr),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Get.toNamed(AppRoutes.invoices),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.point_of_sale_rounded,
                      color: colorScheme.secondary,
                    ),
                    title: Text('shifts_title'.tr),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Get.toNamed(AppRoutes.shifts),
                  ),
                  Obx(() {
                    if (!controller.canSellOnCreditObs.value) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.contacts_outlined,
                            color: AppTheme.warningColor,
                          ),
                          title: Text('customers_and_debts_title'.tr),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Get.toNamed(AppRoutes.customers),
                        ),
                      ],
                    );
                  }),
                  if (controller.isOwner) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.assessment_outlined,
                        color: AppTheme.successColor,
                      ),
                      title: Text('financial_reports_title'.tr),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.toNamed(AppRoutes.reports),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.local_shipping_outlined,
                        color: colorScheme.secondary,
                      ),
                      title: Text('purchases_title'.tr),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.toNamed(AppRoutes.purchases),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.money_off_csred_rounded,
                        color: Color(0xFF8B5CF6),
                      ),
                      title: Text('expenses_title'.tr),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.toNamed(AppRoutes.expenses),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.people_outline_rounded,
                        color: colorScheme.primary,
                      ),
                      title: Text('staff_title'.tr),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.toNamed(AppRoutes.staff),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.category_outlined,
                        color: colorScheme.primary,
                      ),
                      title: Text('manage_categories'.tr),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Get.toNamed(AppRoutes.categories),
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.print_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text('thermal_printer_title'.tr),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Get.toNamed(AppRoutes.printer),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.notifications_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text('notifications_title'.tr),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Get.toNamed(AppRoutes.notifications),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            _SectionHeader(title: 'preferences_section'.tr),
            Card(
              child: Column(
                children: [
                  Obx(
                    () => SwitchListTile(
                      secondary: Icon(
                        appSettings.isDarkMode.value
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: colorScheme.primary,
                      ),
                      title: Text('dark_mode'.tr),
                      subtitle: Text(
                        appSettings.isDarkMode.value
                            ? 'dark_mode'.tr
                            : 'light_mode'.tr,
                      ),
                      value: appSettings.isDarkMode.value,
                      onChanged: appSettings.setDarkMode,
                    ),
                  ),
                  const Divider(height: 1),
                  Obx(
                    () => ListTile(
                      leading: Icon(
                        Icons.language_rounded,
                        color: colorScheme.primary,
                      ),
                      title: Text('language_label'.tr),
                      subtitle: Text(
                        appSettings.isArabic ? 'arabic'.tr : 'english'.tr,
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: appSettings.toggleLanguage,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(76, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: Text(
                          appSettings.isArabic
                              ? 'switch_to_en'.tr
                              : 'switch_to_ar'.tr,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Obx(
                    () => ListTile(
                      leading: controller.isSyncingAll.value
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.sync_rounded,
                              color: colorScheme.primary,
                            ),
                      title: Text('manual_sync_title'.tr),
                      subtitle: Text('manual_sync_subtitle'.tr),
                      onTap: controller.isSyncingAll.value
                          ? null
                          : controller.syncAllNow,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            _SectionHeader(title: 'account_section'.tr),
            Card(
              child: Column(
                children: [
                  if (controller.isOwner) ...[
                    ListTile(
                      leading: Icon(
                        Icons.edit_outlined,
                        color: colorScheme.primary,
                      ),
                      title: Text('edit_store_settings'.tr),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _openEditStoreDialog(context),
                    ),
                    const Divider(height: 1),
                  ],
                  ListTile(
                    leading: Icon(
                      Icons.lock_reset_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text('change_password_title'.tr),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openChangePasswordDialog(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            _SectionHeader(title: 'about_support_section'.tr),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.privacy_tip_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text('legal_menu_title'.tr),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LegalView(initialTab: 0),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.support_agent_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text('contact_support_title'.tr),
                    subtitle: const Text(
                      kSupportEmail,
                      textDirection: TextDirection.ltr,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: launchSupportEmail,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.primary,
                side: BorderSide(color: colorScheme.primary),
                minimumSize: const Size(double.infinity, 50),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: Text('logout'.tr),
            ),

            if (controller.isOwner) ...[
              const SizedBox(height: 12),
              Obx(
                () => FilledButton.icon(
                  onPressed: controller.isSubmitting.value
                      ? null
                      : () => _openDeleteAccountDialog(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  icon: controller.isSubmitting.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.delete_forever_rounded),
                  label: Text('delete_account_button'.tr),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openEditStoreDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _EditStoreDialog(controller: controller),
    );
  }

  Future<void> _openChangePasswordDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ChangePasswordDialog(controller: controller),
    );
  }

  Future<void> _openDeleteAccountDialog(BuildContext context) async {
    final confirmedPassword = await showDialog<String>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (confirmedPassword != null && confirmedPassword.isNotEmpty) {
      await controller.deleteAccount(password: confirmedPassword);
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('logout'.tr),
        content: Text('logout_confirm_message'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(110, 42),
            ),
            child: Text('logout'.tr),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.logout();
    }
  }
}

class _EditStoreDialog extends StatefulWidget {
  const _EditStoreDialog({required this.controller});

  final SettingsController controller;

  @override
  State<_EditStoreDialog> createState() => _EditStoreDialogState();
}

class _EditStoreDialogState extends State<_EditStoreDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late String _selectedCurrency;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: widget.controller.storeNameObs.value,
    );
    _selectedCurrency = widget.controller.currencyObs.value;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.controller.updateStore(
      name: _nameCtrl.text.trim(),
      currency: _selectedCurrency,
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('edit_store_settings'.tr),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _nameCtrl,
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'val_store_name_required'.tr
                  : null,
              decoration: InputDecoration(labelText: 'store_name_label'.tr),
            ),
            const SizedBox(height: 14),
            CurrencyDropdownField(
              selectedSymbol: _selectedCurrency,
              onChanged: (value) => setState(() => _selectedCurrency = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr),
        ),
        Obx(
          () => FilledButton(
            onPressed: widget.controller.isSubmitting.value ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            child: Text('save_changes'.tr),
          ),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.controller});

  final SettingsController controller;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.controller.changePassword(
      currentPassword: _currentCtrl.text,
      newPassword: _newCtrl.text,
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('change_password_title'.tr),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _currentCtrl,
                obscureText: true,
                validator: (v) => (v == null || v.isEmpty)
                    ? 'val_password_required'.tr
                    : null,
                decoration: InputDecoration(
                  labelText: 'current_password_label'.tr,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newCtrl,
                obscureText: true,
                validator: (v) => (v == null || v.length < 6)
                    ? 'val_password_short'.tr
                    : null,
                decoration: InputDecoration(
                  labelText: 'new_password_label'.tr,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmCtrl,
                obscureText: true,
                validator: (v) => v != _newCtrl.text
                    ? 'val_passwords_mismatch'.tr
                    : null,
                decoration: InputDecoration(
                  labelText: 'confirm_password_label'.tr,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr),
        ),
        Obx(
          () => FilledButton(
            onPressed: widget.controller.isSubmitting.value ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            child: Text('save'.tr),
          ),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_passwordCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: colorScheme.error),
          const SizedBox(width: 8),
          Expanded(child: Text('delete_account_title'.tr)),
        ],
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'delete_account_warning'.tr,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: true,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'val_password_required'.tr : null,
              decoration: InputDecoration(
                labelText: 'confirm_with_password_label'.tr,
                prefixIcon: const Icon(Icons.lock_outline),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: Colors.white,
            minimumSize: const Size(110, 42),
          ),
          child: Text('confirm_delete_account'.tr),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SettingsBadge extends StatelessWidget {
  const _SettingsBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
