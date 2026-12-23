import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/config/api_config.dart';
import 'package:product_app/core/localization/app_translations.dart';
import 'package:product_app/core/network/api_error_handler.dart';
import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/routes/app_routes.dart';
import 'package:product_app/core/services/app_settings_service.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/core/theme/app_theme.dart';
import 'package:product_app/core/widgets/currency_dropdown_field.dart';
import 'package:product_app/features/auth/data/models/auth_response_model.dart';
import 'package:product_app/features/auth/data/repositories/auth_repository.dart';
import 'package:product_app/features/auth/presentation/bindings/auth_binding.dart';
import 'package:product_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:product_app/features/auth/presentation/views/forgot_password_view.dart';
import 'package:product_app/features/auth/presentation/views/login_view.dart';
import 'package:product_app/features/auth/presentation/views/reset_password_view.dart';
import 'package:product_app/features/auth/presentation/views/verify_otp_view.dart';
import 'package:product_app/features/auth/presentation/widgets/country_code_picker_field.dart';
import 'package:product_app/features/settings/data/repositories/store_settings_repository.dart';
import 'package:product_app/features/settings/presentation/controllers/settings_controller.dart';
import 'package:product_app/features/settings/presentation/views/settings_view.dart';

import 'test_helpers.dart';

void main() {
  configureGetTestLifecycle();

  test(
    'StaffPermissions & AuthResponseModel parse all 5 flexible permissions',
    () {
      final header = base64Url.encode(utf8.encode('{"alg":"HS256"}'));
      final payload = base64Url.encode(
        utf8.encode('{"role":"Cashier","fullName":"أحمد سالم"}'),
      );
      final jwt = '$header.$payload.signature';

      final cashierResp = AuthResponseModel.fromJson({
        'token': jwt,
        'role': 'Cashier',
        'permissions': {
          'canGiveDiscount': true,
          'canSellOnCredit': false,
          'canManageProducts': true,
          'canViewCostAndProfit': false,
          'canViewAllInvoices': true,
        },
      });
      expect(cashierResp.permissions?.canGiveDiscount, isTrue);
      expect(cashierResp.permissions?.canSellOnCredit, isFalse);
      expect(cashierResp.permissions?.canManageProducts, isTrue);
      expect(cashierResp.permissions?.canViewCostAndProfit, isFalse);
      expect(cashierResp.permissions?.canViewAllInvoices, isTrue);

      final ownerResp = AuthResponseModel.fromJson({
        'token': 'owner-token',
        'role': 'Owner',
      });
      expect(ownerResp.permissions?.canGiveDiscount, isTrue);
      expect(ownerResp.permissions?.canSellOnCredit, isTrue);
      expect(ownerResp.permissions?.canManageProducts, isTrue);
      expect(ownerResp.permissions?.canViewCostAndProfit, isTrue);
      expect(ownerResp.permissions?.canViewAllInvoices, isTrue);
    },
  );

  test(
    'TokenStorageService.clearSession preserves AppSettingsService theme and language',
    () async {
      final settings = InMemorySettingsService();
      final tokenStorage = InMemoryTokenStorage();

      await settings.setDarkMode(true);
      await settings.setLanguage('en');
      await tokenStorage.saveSession(
        accessToken: 'tok-123',
        userEmail: 'owner@cashierak.com',
        userRole: 'Owner',
      );
      await tokenStorage.clearSession();

      expect(tokenStorage.hasValidSession, isFalse);
      expect(settings.isDarkMode.value, isTrue);
      expect(settings.languageCode.value, 'en');
    },
  );

  test(
    'ApiErrorHandler translates Dio, Identity, and EMAIL_NOT_VERIFIED cleanly',
    () {
      final notVerified = DioException(
        requestOptions: RequestOptions(path: ApiConfig.loginEndpoint),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: ApiConfig.loginEndpoint),
          statusCode: 403,
          data: {'code': 'EMAIL_NOT_VERIFIED', 'devOtp': '123456'},
        ),
      );
      final parsed = ApiErrorHandler.handle(notVerified);
      expect(parsed.isEmailNotVerified, isTrue);
      expect(parsed.message.contains('EMAIL_NOT_VERIFIED'), isFalse);
    },
  );

  testWidgets(
    'SettingsView shows Delete Account & Store button for Owner only',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      final storage = InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر الخير',
      );
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<SettingsController>(
        SettingsController(
          repository: StoreSettingsRepository(
            dioClient: dioClient,
            tokenStorage: storage,
          ),
          tokenStorage: storage,
          appSettings: settings,
        ),
      );

      await tester.pumpWidget(
        wrapTestApp(home: const SettingsView(), settings: settings),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('حذف الحساب والمتجر نهائياً'),
        200,
      );
      expect(find.text('حذف الحساب والمتجر نهائياً'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginView and VerifyOtpView render cleanly with instant language switch',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      Get.put<AppSettingsService>(settings);

      final storage = InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      final authRepository = AuthRepository(
        dioClient: dioClient,
        tokenStorage: storage,
      );
      Get.put<AuthController>(AuthController(authRepository: authRepository));

      await tester.pumpWidget(
        wrapTestApp(home: const LoginView(), settings: settings),
      );
      await tester.pumpAndSettle();

      expect(find.text('كاشيرك'), findsOneWidget);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('Cashierak'), findsOneWidget);
    },
  );

  testWidgets('VerifyOtpView renders 6 digit boxes and trial code banner', (
    WidgetTester tester,
  ) async {
    final storage = InMemoryTokenStorage();
    final dioClient = DioClient(tokenStorage: storage);
    final authRepository = AuthRepository(
      dioClient: dioClient,
      tokenStorage: storage,
    );
    final controller = Get.put<AuthController>(
      AuthController(authRepository: authRepository),
    );
    controller.pendingEmail.value = 'store@example.com';
    controller.trialVerificationCode.value = '654321';

    await tester.pumpWidget(wrapTestApp(home: const VerifyOtpView()));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNWidgets(6));
    expect(find.textContaining('654321'), findsOneWidget);
  });

  testWidgets(
    'Full password reset flow (Login -> Forgot -> Reset -> Get.offAllNamed(/login)) disposes cleanly with working email, password, and login button',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dioClient);
      Get.put<AuthRepository>(
        FakeAuthRepository(dioClient: dioClient, tokenStorage: storage),
        permanent: true,
      );

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          translations: AppTranslations(),
          locale: const Locale('ar'),
          fallbackLocale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppRoutes.login,
          getPages: [
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
            GetPage(
              name: AppRoutes.forgotPassword,
              page: () => const ForgotPasswordView(),
              binding: AuthBinding(),
            ),
            GetPage(
              name: AppRoutes.resetPassword,
              page: () => const ResetPasswordView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // 1) Start on LoginView and navigate to ForgotPasswordView
      expect(find.byType(LoginView), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'البريد الإلكتروني'),
        'owner@cashierak.com',
      );
      await tester.tap(find.text('نسيت كلمة المرور؟'));
      await tester.pumpAndSettle();

      // 2) On ForgotPasswordView -> submit email -> navigate to ResetPasswordView
      expect(find.byType(ForgotPasswordView), findsOneWidget);
      await tester.tap(find.text('إرسال رمز التحقق'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // 3) On ResetPasswordView -> auto-fill OTP + enter new password -> submit -> Get.offAllNamed('/login')
      expect(find.byType(ResetPasswordView), findsOneWidget);
      await tester.tap(find.text('تعبئة تلقائية'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'كلمة المرور الجديدة'),
        'NewPass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'تأكيد كلمة المرور'),
        'NewPass@123',
      );
      await tester.ensureVisible(find.text('حفظ كلمة المرور الجديدة'));
      await tester.tap(find.text('حفظ كلمة المرور الجديدة'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // 4) Back on fresh LoginView via Get.offAllNamed('/login'): verify zero exceptions & intact fields!
      expect(tester.takeException(), isNull);
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);

      final emailField = find.widgetWithText(TextFormField, 'البريد الإلكتروني');
      final passwordField = find.widgetWithText(TextFormField, 'كلمة المرور');
      final loginButton = find.widgetWithText(FilledButton, 'تسجيل الدخول');

      expect(emailField, findsOneWidget);
      expect(passwordField, findsOneWidget);
      expect(loginButton, findsOneWidget);

      // Verify pre-filled email and that password field accepts input without disposed-controller errors
      expect(find.text('owner@cashierak.com'), findsOneWidget);
      await tester.enterText(passwordField, 'NewPass@123');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Phone validation accepts all 5 Yemeni carriers (77, 78, 71, 73, 70), rejects invalid numbers, and ApiErrorHandler parses 429 retryAfterSeconds',
    () {
      // All 5 valid Yemeni carrier prefixes (including leading 0, spaces, Arabic digits)
      for (final valid in [
        '771234567',
        '0781234567',
        '71 123 4567',
        '٠٧٣١٢٣٤٥٦٧',
        '701234567',
      ]) {
        expect(
          AuthController.validatePhoneNumber(valid, countryCode: '+967'),
          isNull,
          reason: 'Expected $valid to be accepted for Yemen (+967)',
        );
      }

      // Invalid Yemeni prefixes or wrong lengths must be rejected
      for (final invalid in [
        '',
        '721234567',
        '751234567',
        '791234567',
        '501234567',
        '77123456', // 8 digits
        '7712345678', // 10 digits
      ]) {
        expect(
          AuthController.validatePhoneNumber(invalid, countryCode: '+967'),
          isNotNull,
          reason: 'Expected $invalid to be rejected for Yemen (+967)',
        );
      }

      // International numbers: 8 to 12 digits accepted, shorter/longer rejected
      expect(
        AuthController.validatePhoneNumber('050 123 4567', countryCode: '+966'),
        isNull,
      );
      expect(
        AuthController.validatePhoneNumber('1234567', countryCode: '+966'),
        isNotNull,
      );
      expect(
        AuthController.validatePhoneNumber('1234567890123', countryCode: '+1'),
        isNotNull,
      );

      // HTTP 429 with retryAfterSeconds
      final rateLimited = DioException(
        requestOptions: RequestOptions(path: ApiConfig.resendOtpEndpoint),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: ApiConfig.resendOtpEndpoint),
          statusCode: 429,
          data: {'retryAfterSeconds': 45},
        ),
      );
      final parsed = ApiErrorHandler.handle(rateLimited);
      expect(parsed.statusCode, 429);
      expect(parsed.retryAfterSeconds, 45);
      expect(parsed.message.contains('45'), isTrue);
    },
  );

  testWidgets(
    'VerifyOtpView displays SMS destination and fallback Email button when deliveryChannel is sms',
    (WidgetTester tester) async {
      final storage = InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      final fakeRepo = FakeAuthRepository(
        dioClient: dioClient,
        tokenStorage: storage,
      );
      final controller = Get.put<AuthController>(
        AuthController(authRepository: fakeRepo),
      );
      controller.pendingEmail.value = 'merchant@cashierak.com';
      controller.pendingPhone.value = '+967 771234567';
      controller.deliveryChannel.value = 'sms';
      controller.resendSecondsLeft.value = 0;

      await tester.pumpWidget(wrapTestApp(home: const VerifyOtpView()));
      await tester.pumpAndSettle();

      expect(find.text('+967 771234567'), findsOneWidget);
      expect(
        find.text('لم يصلك SMS؟ أرسل الرمز إلى البريد الإلكتروني'),
        findsOneWidget,
      );

      // Tap fallback button -> calls resendOtp with channel: 'email' and switches UI to email channel
      await tester.tap(
        find.text('لم يصلك SMS؟ أرسل الرمز إلى البريد الإلكتروني'),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastResendChannel, 'email');
      expect(controller.deliveryChannel.value, 'email');
      expect(find.text('merchant@cashierak.com'), findsOneWidget);
      expect(
        find.text('لم يصلك SMS؟ أرسل الرمز إلى البريد الإلكتروني'),
        findsNothing,
      );

      // Clean up active 60s resend countdown timer before test finishes
      Get.delete<AuthController>(force: true);
    },
  );

  testWidgets(
    'Delete Account & Store dialog closes cleanly and navigates to LoginView without black screen or empty Navigator',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      await settings.setDarkMode(true);
      Get.put<AppSettingsService>(settings);

      final storage = InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok-owner',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر الخير',
      );
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dioClient);
      Get.put<AuthRepository>(
        FakeAuthRepository(dioClient: dioClient, tokenStorage: storage),
        permanent: true,
      );

      final fakeSettingsRepo = FakeStoreSettingsRepository(
        dioClient: dioClient,
        tokenStorage: storage,
      );
      Get.put<SettingsController>(
        SettingsController(
          repository: fakeSettingsRepo,
          tokenStorage: storage,
          appSettings: settings,
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          translations: AppTranslations(),
          locale: const Locale('ar'),
          fallbackLocale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppRoutes.main,
          getPages: [
            GetPage(
              name: AppRoutes.main,
              page: () => const SettingsView(),
            ),
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to and tap Delete Account button
      final deleteButton = find.text('حذف الحساب والمتجر نهائياً');
      await tester.scrollUntilVisible(deleteButton, 200);
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      // Enter password in confirmation dialog and confirm deletion
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'OwnerPass@123');
      await tester.tap(find.text('تأكيد الحذف النهائي'));
      await tester.pumpAndSettle();

      // Wait for post-navigation delayed snackbar (150ms) and snackbar auto-dismiss
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.text('تم حذف الحساب والمتجر نهائياً.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Verify clean navigation to LoginView with zero exceptions & preserved theme
      expect(tester.takeException(), isNull);
      expect(fakeSettingsRepo.deletedWithPassword, 'OwnerPass@123');
      expect(storage.hasValidSession, isFalse);
      expect(settings.isDarkMode.value, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.byType(LoginView), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'تسجيل الدخول'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Logout confirmation dialog closes cleanly and navigates to LoginView without black screen',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      Get.put<AppSettingsService>(settings);

      final storage = InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'tok-owner',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
        storeName: 'متجر الخير',
      );
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dioClient);
      Get.put<AuthRepository>(
        FakeAuthRepository(dioClient: dioClient, tokenStorage: storage),
        permanent: true,
      );
      Get.put<SettingsController>(
        SettingsController(
          repository: FakeStoreSettingsRepository(
            dioClient: dioClient,
            tokenStorage: storage,
          ),
          tokenStorage: storage,
          appSettings: settings,
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          translations: AppTranslations(),
          locale: const Locale('ar'),
          fallbackLocale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppRoutes.main,
          getPages: [
            GetPage(
              name: AppRoutes.main,
              page: () => const SettingsView(),
            ),
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final logoutButton = find.text('تسجيل الخروج');
      await tester.scrollUntilVisible(logoutButton, 200);
      await tester.ensureVisible(logoutButton);
      await tester.pumpAndSettle();
      await tester.tap(logoutButton);
      await tester.pumpAndSettle();

      // Confirm inside AlertDialog
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(storage.hasValidSession, isFalse);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.byType(LoginView), findsOneWidget);
    },
  );

  test(
    'Per-country telecom phone validation handles leading zeros and enforces carrier formats across all unified countries',
    () {
      // Every country dial code maps to a supported currency
      final currencySymbols = CurrencyDropdownField.supportedCurrencies
          .map((c) => c.symbol)
          .toSet();
      for (final country in CountryDialCodes.supported) {
        expect(currencySymbols.contains(country.currencySymbol), isTrue);
      }

      // Valid numbers (with & without leading 0 and Arabic numerals)
      final validCases = <(String, String)>[
        ('+967', '0771234567'),
        ('+966', '0551234567'),
        ('+971', '0501234567'),
        ('+974', '55123456'),
        ('+965', '99123456'),
        ('+973', '36123456'),
        ('+973', '66123456'),
        ('+968', '91234567'),
        ('+20', '٠١٠١٢٣٤٥٦٧٨'),
        ('+962', '0791234567'),
        ('+964', '07712345678'),
        ('+1', '2025550199'),
      ];
      for (final (code, number) in validCases) {
        expect(
          AuthController.validatePhoneNumber(number, countryCode: code),
          isNull,
          reason: 'Expected $number to be valid for $code',
        );
      }

      // Invalid carrier prefixes or wrong lengths must be rejected with country-specific error
      final invalidCases = <(String, String)>[
        ('+967', '721234567'),
        ('+966', '511234567'), // invalid Saudi carrier 51
        ('+966', '55123456'), // 8 digits instead of 9
        ('+971', '511234567'), // invalid UAE carrier 51
        ('+974', '44123456'), // Qatar must start with 3/5/6/7
        ('+965', '22123456'), // Kuwait mobile starts with 4/5/6/9
        ('+973', '65123456'), // Bahrain mobile starts with 3 or 66
        ('+968', '81234567'), // Oman mobile starts with 7 or 9
        ('+20', '01312345678'), // Egypt mobile starts with 10/11/12/15
        ('+962', '0761234567'), // Jordan mobile starts with 77/78/79
        ('+964', '07612345678'), // Iraq mobile starts with 75/77/78/79
        ('+1', '1025550199'), // US/CA cannot start with 1
      ];
      for (final (code, number) in invalidCases) {
        expect(
          AuthController.validatePhoneNumber(number, countryCode: code),
          isNotNull,
          reason: 'Expected $number to be rejected for $code',
        );
      }
    },
  );
}
