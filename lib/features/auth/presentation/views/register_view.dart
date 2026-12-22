import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/currency_dropdown_field.dart';
import '../../../settings/views/legal_view.dart';
import '../controllers/auth_controller.dart';
import '../widgets/country_code_picker_field.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _storeNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;
  bool _acceptedTerms = false;
  String _selectedCountryCode = '+967';
  late String _selectedCurrency;
  late final TapGestureRecognizer _privacyTapRecognizer;
  late final TapGestureRecognizer _termsTapRecognizer;

  AuthController get _controller => Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    _selectedCurrency = _controller.selectedCurrency.value;
    _privacyTapRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegal(initialTab: 0);
    _termsTapRecognizer = TapGestureRecognizer()
      ..onTap = () => _openLegal(initialTab: 1);
  }

  @override
  void dispose() {
    _privacyTapRecognizer.dispose();
    _termsTapRecognizer.dispose();
    _fullNameController.dispose();
    _storeNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _openLegal({required int initialTab}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LegalView(initialTab: initialTab),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_acceptedTerms) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await _controller.register(
      fullName: _fullNameController.text.trim(),
      storeName: _storeNameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      currency: _selectedCurrency,
      countryCode: _selectedCountryCode,
      phoneNumber: _phoneController.text.trim(),
    );
    if (ok && mounted) {
      _passwordController.clear();
      _confirmPasswordController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('register_appbar'.tr),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.storefront_rounded,
                        size: 36,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'register_title'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'register_subtitle'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _fullNameController,
                              textInputAction: TextInputAction.next,
                              validator: _controller.validateFullName,
                              decoration: InputDecoration(
                                labelText: 'full_name_label'.tr,
                                hintText: 'full_name_hint'.tr,
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _storeNameController,
                              textInputAction: TextInputAction.next,
                              validator: _controller.validateStoreName,
                              decoration: InputDecoration(
                                labelText: 'store_name_label'.tr,
                                hintText: 'store_name_hint'.tr,
                                prefixIcon: const Icon(
                                  Icons.store_mall_directory_outlined,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            CurrencyDropdownField(
                              selectedSymbol: _selectedCurrency,
                              onChanged: (value) {
                                setState(() => _selectedCurrency = value);
                                _controller.selectCurrency(value);
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: _controller.validateEmail,
                              decoration: InputDecoration(
                                labelText: 'email_label'.tr,
                                hintText: 'email_hint'.tr,
                                prefixIcon: const Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CountryCodePickerButton(
                                  selectedCode: _selectedCountryCode,
                                  onChanged: (code) {
                                    setState(() => _selectedCountryCode = code);
                                  },
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    textDirection: TextDirection.ltr,
                                    textInputAction: TextInputAction.next,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9٠-٩۰-۹\s\-]'),
                                      ),
                                    ],
                                    validator: (value) =>
                                        AuthController.validatePhoneNumber(
                                          value,
                                          countryCode: _selectedCountryCode,
                                        ),
                                    decoration: InputDecoration(
                                      labelText: 'mobile_number_label'.tr,
                                      hintText: _selectedCountryCode == '+967'
                                          ? '77XXXXXXX'
                                          : 'mobile_number_hint'.tr,
                                      prefixIcon: const Icon(
                                        Icons.phone_android_rounded,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _isPasswordHidden,
                              textInputAction: TextInputAction.next,
                              validator: _controller.validatePassword,
                              decoration: InputDecoration(
                                labelText: 'password_label'.tr,
                                hintText: 'password_hint'.tr,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () =>
                                        _isPasswordHidden = !_isPasswordHidden,
                                  ),
                                  tooltip: _isPasswordHidden
                                      ? 'show_password'.tr
                                      : 'hide_password'.tr,
                                  icon: Icon(
                                    _isPasswordHidden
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
                                    _passwordController.text,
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
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Checkbox(
                                  value: _acceptedTerms,
                                  onChanged: (value) {
                                    setState(
                                      () => _acceptedTerms = value ?? false,
                                    );
                                  },
                                ),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.5,
                                        color: colorScheme.onSurface,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: 'agree_terms_prefix'.tr,
                                        ),
                                        TextSpan(
                                          text: 'privacy_policy_link'.tr,
                                          recognizer: _privacyTapRecognizer,
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                        TextSpan(
                                          text: 'agree_terms_and'.tr,
                                        ),
                                        TextSpan(
                                          text: 'terms_of_use_link'.tr,
                                          recognizer: _termsTapRecognizer,
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Obx(
                              () => FilledButton(
                                onPressed:
                                    (_controller.isLoading.value ||
                                        !_acceptedTerms)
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
                                    : Text('create_account_button'.tr),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'have_account_question'.tr,
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      TextButton(
                        onPressed: () {
                          if (Get.previousRoute == AppRoutes.login) {
                            Navigator.of(context).pop();
                          } else {
                            Get.offAllNamed(AppRoutes.login);
                          }
                        },
                        child: Text(
                          'login_button'.tr,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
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
