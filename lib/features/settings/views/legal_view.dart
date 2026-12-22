import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';

const String kSupportEmail = 'cashierak.app@gmail.com';

Future<void> launchSupportEmail() async {
  final subject = Uri.encodeComponent('support_email_subject'.tr);
  final mailUri = Uri.parse('mailto:$kSupportEmail?subject=$subject');

  var launched = false;
  try {
    launched = await launchUrl(mailUri, mode: LaunchMode.externalApplication);
  } catch (_) {
    launched = false;
  }

  if (!launched) {
    await Clipboard.setData(const ClipboardData(text: kSupportEmail));
    if (Get.overlayContext != null) {
      Get.snackbar(
        'contact_support_title'.tr,
        'support_email_copied'.trParams({'email': kSupportEmail}),
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        backgroundColor: AppTheme.primaryColor,
        colorText: Colors.white,
      );
    }
  }
}

class LegalView extends StatefulWidget {
  const LegalView({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<LegalView> createState() => _LegalViewState();
}

class _LegalViewState extends State<LegalView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    var resolvedTab = widget.initialTab;
    final args = Get.arguments;
    if (args is int && args >= 0 && args <= 1) {
      resolvedTab = args;
    }
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: resolvedTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('legal_title'.tr),
        bottom: TabBar(
          controller: _tabController,
          labelColor: colorScheme.primary,
          unselectedLabelColor: colorScheme.onSurfaceVariant,
          indicatorColor: colorScheme.primary,
          tabs: [
            Tab(text: 'privacy_policy_tab'.tr),
            Tab(text: 'terms_of_use_tab'.tr),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tabController,
          children: [
            _PrivacyPolicyTab(),
            _TermsOfUseTab(),
          ],
        ),
      ),
    );
  }
}

class _PrivacyPolicyTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _LegalSectionCard(
          icon: Icons.inventory_2_outlined,
          title: 'privacy_s1_title'.tr,
          body: 'privacy_s1_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.verified_user_outlined,
          title: 'privacy_s2_title'.tr,
          body: 'privacy_s2_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.cloud_sync_outlined,
          title: 'privacy_s3_title'.tr,
          body: 'privacy_s3_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.shield_outlined,
          title: 'privacy_s4_title'.tr,
          body: 'privacy_s4_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.delete_sweep_outlined,
          title: 'privacy_s5_title'.tr,
          body: 'privacy_s5_body'.tr,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.support_agent_rounded,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'privacy_s6_title'.tr,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'privacy_s6_body'.tr,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.65,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: launchSupportEmail,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.email_outlined,
                          size: 20,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            kSupportEmail,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TermsOfUseTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _LegalSectionCard(
          icon: Icons.storefront_outlined,
          title: 'terms_s1_title'.tr,
          body: 'terms_s1_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.admin_panel_settings_outlined,
          title: 'terms_s2_title'.tr,
          body: 'terms_s2_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.sync_rounded,
          title: 'terms_s3_title'.tr,
          body: 'terms_s3_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.gpp_good_outlined,
          title: 'terms_s4_title'.tr,
          body: 'terms_s4_body'.tr,
        ),
        const SizedBox(height: 12),
        _LegalSectionCard(
          icon: Icons.update_rounded,
          title: 'terms_s5_title'.tr,
          body: 'terms_s5_body'.tr,
        ),
      ],
    );
  }
}

class _LegalSectionCard extends StatelessWidget {
  const _LegalSectionCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: TextStyle(
                fontSize: 14,
                height: 1.68,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
