import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/storage/staff_permissions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/staff_model.dart';
import '../controllers/staff_controller.dart';

class StaffView extends GetView<StaffController> {
  const StaffView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('staff_title'.tr)),
      body: Obx(() {
        if (controller.isLoading.value && controller.staffList.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.isNotEmpty &&
            controller.staffList.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 46,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    controller.errorMessage.value,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 170,
                    child: FilledButton(
                      onPressed: controller.fetchStaff,
                      child: Text('retry'.tr),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (controller.staffList.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.fetchStaff(showLoader: false),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 110),
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.people_outline_rounded,
                        size: 56,
                        color: colorScheme.primary.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'no_staff_title'.tr,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'no_staff_subtitle'.tr,
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchStaff(showLoader: false),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
            itemCount: controller.staffList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final member = controller.staffList[index];
              final statusColor = member.isActive
                  ? AppTheme.successColor
                  : colorScheme.error;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colorScheme.primary.withValues(
                              alpha: 0.12,
                            ),
                            child: Icon(
                              Icons.person_outline_rounded,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member.fullName,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  member.email,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              member.isActive
                                  ? 'staff_active'.tr
                                  : 'staff_inactive'.tr,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                _openEditPermissionsSheet(context, member),
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            label: Text('edit_permissions_button'.tr),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                controller.toggleStaffStatus(member),
                            icon: Icon(
                              member.isActive
                                  ? Icons.block_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: member.isActive
                                  ? colorScheme.error
                                  : AppTheme.successColor,
                            ),
                            label: Text(
                              member.isActive
                                  ? 'deactivate_staff'.tr
                                  : 'activate_staff'.tr,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddStaffSheet(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text('add_staff'.tr),
      ),
    );
  }

  Future<void> _openAddStaffSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AddStaffSheet(controller: controller),
    );
  }

  Future<void> _openEditPermissionsSheet(
    BuildContext context,
    StaffMemberModel member,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditPermissionsSheet(
        controller: controller,
        member: member,
      ),
    );
  }
}

class _PermissionsSwitchGroup extends StatelessWidget {
  const _PermissionsSwitchGroup({
    required this.permissions,
    required this.onChanged,
  });

  final StaffPermissions permissions;
  final ValueChanged<StaffPermissions> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('perm_give_discount'.tr),
          value: permissions.canGiveDiscount,
          onChanged: (v) => onChanged(permissions.copyWith(canGiveDiscount: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('perm_sell_on_credit'.tr),
          value: permissions.canSellOnCredit,
          onChanged: (v) => onChanged(permissions.copyWith(canSellOnCredit: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('perm_manage_products'.tr),
          value: permissions.canManageProducts,
          onChanged: (v) =>
              onChanged(permissions.copyWith(canManageProducts: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('perm_view_cost_profit'.tr),
          value: permissions.canViewCostAndProfit,
          onChanged: (v) =>
              onChanged(permissions.copyWith(canViewCostAndProfit: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('perm_view_all_invoices'.tr),
          value: permissions.canViewAllInvoices,
          onChanged: (v) =>
              onChanged(permissions.copyWith(canViewAllInvoices: v)),
        ),
      ],
    );
  }
}

class _AddStaffSheet extends StatefulWidget {
  const _AddStaffSheet({required this.controller});

  final StaffController controller;

  @override
  State<_AddStaffSheet> createState() => _AddStaffSheetState();
}

class _AddStaffSheetState extends State<_AddStaffSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  StaffPermissions _permissions = const StaffPermissions();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.controller.addStaff(
      fullName: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      permissions: _permissions,
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom +
        16;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
        child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'add_staff_title'.tr,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'val_full_name_required'.tr
                  : null,
              decoration: InputDecoration(
                labelText: 'full_name_label'.tr,
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => (v == null || !v.contains('@'))
                  ? 'val_email_invalid'.tr
                  : null,
              decoration: InputDecoration(
                labelText: 'email_label'.tr,
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: true,
              validator: (v) => (v == null || v.length < 6)
                  ? 'val_password_short'.tr
                  : null,
              decoration: InputDecoration(
                labelText: 'password_label'.tr,
                prefixIcon: const Icon(Icons.lock_outline),
              ),
            ),
            const Divider(height: 24),
            Text(
              'staff_permissions_section'.tr,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            _PermissionsSwitchGroup(
              permissions: _permissions,
              onChanged: (next) => setState(() => _permissions = next),
            ),
            const SizedBox(height: 16),
            Obx(
              () => FilledButton(
                onPressed: widget.controller.isSubmitting.value
                    ? null
                    : _submit,
                child: Text('save'.tr),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _EditPermissionsSheet extends StatefulWidget {
  const _EditPermissionsSheet({
    required this.controller,
    required this.member,
  });

  final StaffController controller;
  final StaffMemberModel member;

  @override
  State<_EditPermissionsSheet> createState() => _EditPermissionsSheetState();
}

class _EditPermissionsSheetState extends State<_EditPermissionsSheet> {
  late StaffPermissions _permissions;

  @override
  void initState() {
    super.initState();
    _permissions = widget.member.permissions;
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.paddingOf(context).bottom +
        16;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'edit_permissions_title'.trParams({
                'name': widget.member.fullName,
              }),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            _PermissionsSwitchGroup(
              permissions: _permissions,
              onChanged: (next) => setState(() => _permissions = next),
            ),
            const SizedBox(height: 18),
            Obx(
              () => FilledButton(
                onPressed: widget.controller.isSubmitting.value
                    ? null
                    : () async {
                        final ok = await widget.controller
                            .updateStaffPermissions(
                              widget.member,
                              _permissions,
                            );
                        if (ok && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                child: Text('save_changes'.tr),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
