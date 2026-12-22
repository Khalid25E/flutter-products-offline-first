import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../widgets/otp_pin_input.dart';

class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({super.key});

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _otpCode = '';
  bool _isNewPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;

  AuthController get _controller => Get.find<AuthController>();

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;
    await _controller.resetPassword(
      code: _otpCode,
      newPassword: _newPasswordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('reset_password_title'.tr),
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
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Icon(
                        Icons.password_rounded,
                        size: 36,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'reset_password_title'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(
                    () => Text(
                      '${'reset_password_subtitle'.tr}\n${_controller.pendingEmail.value}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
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
                            Text(
                              '${'trial_code_hint'.tr} $trialCode',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.successColor,
                              ),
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
                      child: Form(
                        key: _formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OtpPinInput(
                              externalCode: _otpCode,
                              onChanged: (value) => _otpCode = value,
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Obx(() {
                                final seconds =
                                    _controller.resendSecondsLeft.value;
                                final isResending =
                                    _controller.isResending.value;
                                return TextButton(
                                  onPressed: (seconds > 0 || isResending)
                                      ? null
                                      : () => _controller.resendOtp(
                                          purpose: 'PasswordReset',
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
                                );
                              }),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _newPasswordController,
                              obscureText: _isNewPasswordHidden,
                              textInputAction: TextInputAction.next,
                              validator: _controller.validatePassword,
                              decoration: InputDecoration(
                                labelText: 'new_password_label'.tr,
                                hintText: 'new_password_hint'.tr,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _isNewPasswordHidden =
                                        !_isNewPasswordHidden,
                                  ),
                                  tooltip: _isNewPasswordHidden
                                      ? 'show_password'.tr
                                      : 'hide_password'.tr,
                                  icon: Icon(
                                    _isNewPasswordHidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _isConfirmPasswordHidden,
                              textInputAction: TextInputAction.done,
                              validator: (value) =>
                                  _controller.validateConfirmPasswordMatch(
                                    value,
                                    _newPasswordController.text,
                                  ),
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: 'confirm_password_label'.tr,
                                hintText: 'confirm_password_hint'.tr,
                                prefixIcon: const Icon(
                                  Icons.lock_reset_outlined,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _isConfirmPasswordHidden =
                                        !_isConfirmPasswordHidden,
                                  ),
                                  tooltip: _isConfirmPasswordHidden
                                      ? 'show_password'.tr
                                      : 'hide_password'.tr,
                                  icon: Icon(
                                    _isConfirmPasswordHidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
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
                                    : Text('reset_password_button'.tr),
                              ),
                            ),
                          ],
                        ),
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
