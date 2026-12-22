import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:product_app/core/localization/app_translations.dart';
import 'package:product_app/core/network/dio_client.dart';
import 'package:product_app/core/routes/app_routes.dart';
import 'package:product_app/core/services/app_settings_service.dart';
import 'package:product_app/core/storage/token_storage_service.dart';
import 'package:product_app/core/theme/app_theme.dart';
import 'package:product_app/features/auth/data/repositories/auth_repository.dart';
import 'package:product_app/features/auth/presentation/bindings/auth_binding.dart';
import 'package:product_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:product_app/features/auth/presentation/views/login_view.dart';
import 'package:product_app/features/auth/presentation/views/register_view.dart';
import 'package:product_app/features/auth/presentation/views/verify_otp_view.dart';
import 'package:product_app/features/onboarding/views/onboarding_view.dart';
import 'package:product_app/features/onboarding/views/splash_view.dart';
import 'package:product_app/features/settings/presentation/controllers/settings_controller.dart';
import 'package:product_app/features/settings/presentation/views/settings_view.dart';
import 'package:product_app/features/settings/views/legal_view.dart';

import 'test_helpers.dart';

GetMaterialApp _buildRoutedApp({
  required String initialRoute,
  required List<GetPage<dynamic>> getPages,
  AppSettingsService? settings,
}) {
  return GetMaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: settings?.themeMode ?? ThemeMode.light,
    translations: AppTranslations(),
    locale: settings?.locale ?? const Locale('ar'),
    fallbackLocale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    initialRoute: initialRoute,
    getPages: getPages,
  );
}

void main() {
  configureGetTestLifecycle();

  testWidgets(
    'SplashView routes automatically to OnboardingView on first launch when has_seen_onboarding is false',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      final storage = InMemoryTokenStorage();
      final dio = DioClient(tokenStorage: storage);
      Get.put<AppSettingsService>(settings);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dio);
      Get.put<AuthRepository>(
        FakeAuthRepository(dioClient: dio, tokenStorage: storage),
        permanent: true,
      );

      await tester.pumpWidget(
        _buildRoutedApp(
          initialRoute: AppRoutes.splash,
          settings: settings,
          getPages: [
            GetPage(name: AppRoutes.splash, page: () => const SplashView()),
            GetPage(
              name: AppRoutes.onboarding,
              page: () => const OnboardingView(),
            ),
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );

      expect(find.byType(SplashView), findsOneWidget);
      final annotated = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.descendant(
          of: find.byType(SplashView),
          matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        ),
      );
      expect(annotated.value, SystemUiOverlayStyle.light);

      // Still showing SplashView at 1000ms (new duration is 1600ms)
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.byType(SplashView), findsOneWidget);

      // Transitions after 1600ms
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNull);
      expect(find.byType(OnboardingView), findsOneWidget);
    },
  );

  testWidgets(
    'SplashView routes automatically to LoginView when has_seen_onboarding is true and user is logged out',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      await settings.setHasSeenOnboarding(true);
      final storage = InMemoryTokenStorage();
      final dio = DioClient(tokenStorage: storage);
      Get.put<AppSettingsService>(settings);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dio);
      Get.put<AuthRepository>(
        FakeAuthRepository(dioClient: dio, tokenStorage: storage),
        permanent: true,
      );

      await tester.pumpWidget(
        _buildRoutedApp(
          initialRoute: AppRoutes.splash,
          settings: settings,
          getPages: [
            GetPage(name: AppRoutes.splash, page: () => const SplashView()),
            GetPage(
              name: AppRoutes.onboarding,
              page: () => const OnboardingView(),
            ),
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );

      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(LoginView), findsOneWidget);
    },
  );

  testWidgets(
    'SplashView routes directly to MainShell when a valid user session exists',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      final storage = InMemoryTokenStorage();
      await storage.saveSession(
        accessToken: 'valid-token',
        userEmail: 'owner@store.com',
        userRole: 'Owner',
      );
      Get.put<AppSettingsService>(settings);
      Get.put<TokenStorageService>(storage);

      await tester.pumpWidget(
        _buildRoutedApp(
          initialRoute: AppRoutes.splash,
          settings: settings,
          getPages: [
            GetPage(name: AppRoutes.splash, page: () => const SplashView()),
            GetPage(
              name: AppRoutes.main,
              page: () => const Scaffold(body: Text('MAIN_SHELL_REACHED')),
            ),
          ],
        ),
      );

      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('MAIN_SHELL_REACHED'), findsOneWidget);
    },
  );

  testWidgets(
    'OnboardingView steps through all 3 slides via Next -> Get Started, persists has_seen_onboarding, and lands cleanly on LoginView',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      final storage = InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<AppSettingsService>(settings);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dioClient);
      Get.put<AuthRepository>(
        FakeAuthRepository(dioClient: dioClient, tokenStorage: storage),
        permanent: true,
      );

      await tester.pumpWidget(
        _buildRoutedApp(
          initialRoute: AppRoutes.onboarding,
          settings: settings,
          getPages: [
            GetPage(
              name: AppRoutes.onboarding,
              page: () => const OnboardingView(),
            ),
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Slide 1
      expect(find.text('بيع أسرع.. حتى بدون إنترنت'), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);
      expect(settings.hasSeenOnboarding, isFalse);

      // Tap Next -> Slide 2
      await tester.tap(find.text('التالي'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('دفتر الديون والطباعة في جيبك'), findsOneWidget);

      // Tap Next -> Slide 3
      await tester.tap(find.text('التالي'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('أرباحك ووردياتك تحت سيطرتك'), findsOneWidget);
      expect(find.text('ابدأ الآن'), findsOneWidget);

      // Tap Get Started -> persists has_seen_onboarding = true & navigates to LoginView
      await tester.tap(find.text('ابدأ الآن'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(settings.hasSeenOnboarding, isTrue);
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(OnboardingView), findsNothing);
    },
  );

  testWidgets(
    'OnboardingView Skip button persists has_seen_onboarding and navigates cleanly to LoginView',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      final storage = InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      Get.put<AppSettingsService>(settings);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dioClient);
      Get.put<AuthRepository>(
        FakeAuthRepository(dioClient: dioClient, tokenStorage: storage),
        permanent: true,
      );

      await tester.pumpWidget(
        _buildRoutedApp(
          initialRoute: AppRoutes.onboarding,
          settings: settings,
          getPages: [
            GetPage(
              name: AppRoutes.onboarding,
              page: () => const OnboardingView(),
            ),
            GetPage(
              name: AppRoutes.login,
              page: () => const LoginView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('تخطي'), findsOneWidget);
      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(settings.hasSeenOnboarding, isTrue);
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(OnboardingView), findsNothing);
    },
  );

  testWidgets(
    'RegisterView enforces terms checkbox, opens LegalView via privacy link without losing form text, and submits once accepted',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      final storage = InMemoryTokenStorage();
      final dioClient = DioClient(tokenStorage: storage);
      final fakeAuthRepo = FakeAuthRepository(
        dioClient: dioClient,
        tokenStorage: storage,
      );
      Get.put<AppSettingsService>(settings);
      Get.put<TokenStorageService>(storage);
      Get.put<DioClient>(dioClient);
      Get.put<AuthRepository>(fakeAuthRepo, permanent: true);
      Get.put<AuthController>(
        AuthController(authRepository: fakeAuthRepo),
        permanent: true,
      );

      await tester.pumpWidget(
        _buildRoutedApp(
          initialRoute: AppRoutes.register,
          settings: settings,
          getPages: [
            GetPage(
              name: AppRoutes.register,
              page: () => const RegisterView(),
              binding: AuthBinding(),
            ),
            GetPage(
              name: AppRoutes.verifyOtp,
              page: () => const VerifyOtpView(),
              binding: AuthBinding(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Fill all required registration fields
      await tester.enterText(
        find.widgetWithText(TextFormField, 'الاسم الكامل'),
        'علي محمد',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'اسم المتجر'),
        'سوبرماركت الأمل',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'البريد الإلكتروني'),
        'ali@alamal.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'رقم الجوال'),
        '771234567',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'كلمة المرور'),
        'StorePass@123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'تأكيد كلمة المرور'),
        'StorePass@123',
      );
      await tester.pumpAndSettle();

      // 1) Button must be disabled when checkbox is unchecked & must NOT invoke register
      final submitFinder = find.widgetWithText(FilledButton, 'إنشاء الحساب');
      await tester.ensureVisible(submitFinder);
      await tester.pumpAndSettle();

      final disabledButton = tester.widget<FilledButton>(submitFinder);
      expect(disabledButton.onPressed, isNull);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();
      expect(fakeAuthRepo.registerCallCount, 0);

      // 2) Tap the Privacy Policy TapGestureRecognizer inside RichText -> opens LegalView
      final richTextFinder = find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('سياسة الخصوصية'),
      );
      expect(richTextFinder, findsOneWidget);
      final richText = tester.widget<RichText>(richTextFinder);
      final rootSpan = richText.text as TextSpan;
      final privacySpan = rootSpan.children!
          .whereType<TextSpan>()
          .firstWhere((span) => span.text == 'سياسة الخصوصية');
      (privacySpan.recognizer! as TapGestureRecognizer).onTap!();
      await tester.pumpAndSettle();

      expect(find.byType(LegalView), findsOneWidget);
      expect(find.text('البيانات التي نجمعها لتشغيل متجرك'), findsOneWidget);

      // Navigate back -> verify typed form data is preserved 100%!
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterView), findsOneWidget);
      expect(find.text('علي محمد'), findsOneWidget);
      expect(find.text('سوبرماركت الأمل'), findsOneWidget);
      expect(find.text('ali@alamal.com'), findsOneWidget);
      expect(find.text('771234567'), findsOneWidget);

      // 3) Check the Checkbox -> button becomes enabled and submits cleanly
      final checkboxFinder = find.byType(Checkbox);
      await tester.ensureVisible(checkboxFinder);
      await tester.pumpAndSettle();
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      final enabledButton = tester.widget<FilledButton>(submitFinder);
      expect(enabledButton.onPressed, isNotNull);

      await tester.tap(submitFinder);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(fakeAuthRepo.registerCallCount, 1);
      expect(fakeAuthRepo.lastRegisteredEmail, 'ali@alamal.com');
      expect(find.byType(VerifyOtpView), findsOneWidget);

      // Clean up active OTP resend countdown timer
      Get.delete<AuthController>(force: true);
    },
  );

  testWidgets(
    'SettingsView opens LegalView, switches between Privacy Policy and Terms of Use tabs, and shows support email with zero overflow or dispose errors',
    (WidgetTester tester) async {
      final settings = InMemorySettingsService();
      Get.put<AppSettingsService>(settings);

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
          repository: FakeStoreSettingsRepository(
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

      // Verify About & Support section + support email in Settings
      final legalTile = find.text('سياسة الخصوصية وشروط الاستخدام');
      await tester.scrollUntilVisible(legalTile, 200);
      await tester.ensureVisible(legalTile);
      await tester.pumpAndSettle();
      expect(find.text('حول التطبيق والدعم'), findsOneWidget);
      expect(find.text('تواصل مع الدعم الفني'), findsOneWidget);
      expect(find.text(kSupportEmail), findsOneWidget);

      // Open LegalView
      await tester.tap(legalTile);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(LegalView), findsOneWidget);
      expect(find.text('البيانات التي نجمعها لتشغيل متجرك'), findsOneWidget);

      // Scroll Privacy Policy ListView to bottom to verify support email is displayed
      await tester.scrollUntilVisible(
        find.text(kSupportEmail),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text(kSupportEmail), findsOneWidget);

      // Switch to Terms of Use tab
      await tester.tap(find.text('شروط الاستخدام'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('طبيعة الخدمة'), findsOneWidget);
      expect(find.text('مسؤولية صاحب المتجر والموظفين'), findsOneWidget);

      // Return to SettingsView and verify clean TabController disposal
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(LegalView), findsNothing);
      expect(find.byType(SettingsView), findsOneWidget);
    },
  );
}
