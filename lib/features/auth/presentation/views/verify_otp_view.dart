import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../widgets/otp_pin_input.dart';

class VerifyOtpView extends StatefulWidget {
  const VerifyOtpView({super.key});

  @override
  State<VerifyOtpView> createState() => _VerifyOtpViewState();
}

class _VerifyOtpViewState extends State<VerifyOtpView> {
  String _otpCode = '';

  AuthController get _controller => Get.find<AuthController>();

  Future<void> _submit() async {
    await _controller.verifyOtp(code: _otpCode);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('verify_otp_title'.tr),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Obx(() {
                      final isSms = _controller.deliveryChannel.value == 'sms';
                      return Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Icon(
                          isSms
                              ? Icons.sms_outlined
                              : Icons.mark_email_read_outlined,
                          size: 38,
                          color: colorScheme.primary,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'verify_otp_title'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(() {
                    final isSms = _controller.deliveryChannel.value == 'sms';
                    final destination = isSms &&
                            _controller.pendingPhone.value.trim().isNotEmpty
                        ? _controller.pendingPhone.value.trim()
                        : _controller.pendingEmail.value.trim();
                    final subtitle = isSms
                        ? 'verify_otp_subtitle_sms'.tr
                        : 'verify_otp_subtitle'.tr;
                    return Column(
                      children: [
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (destination.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            destination,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ],
                    );
                  }),
                  const SizedBox(height: 20),
                  Obx(() {
                    final trialCode = _controller.trialVerificationCode.value;
                    if (trialCode.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.successColor.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_user_outlined,
                                  color: AppTheme.successColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${'trial_code_hint'.tr} $trialCode',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.successColor,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    setState(() => _otpCode = trialCode);
                                  },
                                  child: Text('fill_now'.tr),
                                ),
                                IconButton(
                                  tooltip: 'copy'.tr,
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: trialCode),
                                    );
                                    Get.snackbar(
                                      'success_title'.tr,
                                      'copied_code'.tr,
                                      snackPosition: SnackPosition.BOTTOM,
                                      margin: const EdgeInsets.all(16),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                    color: AppTheme.successColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OtpPinInput(
                            externalCode: _otpCode,
                            onChanged: (value) => _otpCode = value,
                          ),
                          const SizedBox(height: 24),
                          Obx(
                            () => FilledButton(
                              onPressed: _controller.isLoading.value
                                  ? null
                                  : _submit,
                              child: _controller.isLoading.value
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: colorScheme.onPrimary,
                                      ),
                                    )
                                  : Text('verify_button'.tr),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Obx(() {
                            final seconds = _controller.resendSecondsLeft.value;
                            final isResending = _controller.isResending.value;
                            final isSms =
                                _controller.deliveryChannel.value == 'sms';
                            final disabled = seconds > 0 || isResending;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextButton(
                                  onPressed: disabled
                                      ? null
                                      : () => _controller.resendOtp(
                                          purpose: 'EmailVerification',
                                          channel: isSms ? 'sms' : 'email',
                                        ),
                                  child: Text(
                                    seconds > 0
                                        ? 'resend_in_seconds'.trParams({
                                            'seconds': '$seconds',
                                          })
                                        : 'resend_code_button'.tr,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isSms) ...[
                                  const SizedBox(height: 6),
                                  OutlinedButton.icon(
                                    onPressed: disabled
                                        ? null
                                        : () => _controller.resendOtp(
                                            purpose: 'EmailVerification',
                                            channel: 'email',
                                          ),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(
                                        double.infinity,
                                        46,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.email_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      seconds > 0
                                          ? '${'otp_fallback_to_email_button'.tr} (${seconds}s)'
                                          : 'otp_fallback_to_email_button'.tr,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
