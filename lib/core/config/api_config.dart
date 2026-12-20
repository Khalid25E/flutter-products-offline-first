class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'http://productapi.runasp.net';

  // Auth
  static const String registerEndpoint = '/api/Auth/register';
  static const String verifyOtpEndpoint = '/api/Auth/verify-otp';
  static const String resendOtpEndpoint = '/api/Auth/resend-otp';
  static const String loginEndpoint = '/api/Auth/login';
  static const String forgotPasswordEndpoint = '/api/Auth/forgot-password';
  static const String resetPasswordEndpoint = '/api/Auth/reset-password';
  static const String changePasswordEndpoint = '/api/Auth/change-password';
  static const String deleteAccountEndpoint = '/api/Auth/delete-account';
  static const String authMeEndpoint = '/api/Auth/me';

  // Products
  static const String productsEndpoint = '/api/Products';
  static String productByIdEndpoint(int id) => '$productsEndpoint/$id';
  static String productByBarcodeEndpoint(String barcode) =>
      '$productsEndpoint/barcode/${Uri.encodeComponent(barcode)}';

  // Categories
  static const String categoriesEndpoint = '/api/Categories';
  static String categoryByIdEndpoint(int id) => '$categoriesEndpoint/$id';

  // Dashboard
  static const String dashboardSummaryEndpoint = '/api/Dashboard/summary';

  // Invoices & Debts
  static const String invoicesEndpoint = '/api/Invoices';
  static String invoiceByIdEndpoint(int id) => '$invoicesEndpoint/$id';
  static String invoiceMarkPaidEndpoint(int id) =>
      '$invoicesEndpoint/$id/mark-paid';
  static String invoiceReturnEndpoint(int id) =>
      '$invoicesEndpoint/$id/return';

  // Customers & Partial Payments
  static const String customersEndpoint = '/api/Customers';
  static String customerByIdEndpoint(int id) => '$customersEndpoint/$id';
  static String customerPaymentsEndpoint(int id) =>
      '$customersEndpoint/$id/payments';

  // Shifts & Cash Drawer
  static const String shiftsEndpoint = '/api/Shifts';
  static const String shiftOpenEndpoint = '$shiftsEndpoint/open';
  static const String shiftCurrentEndpoint = '$shiftsEndpoint/current';
  static String shiftCloseEndpoint(int id) => '$shiftsEndpoint/$id/close';

  // Purchases
  static const String purchasesEndpoint = '/api/Purchases';
  static String purchaseByIdEndpoint(int id) => '$purchasesEndpoint/$id';

  // Expenses
  static const String expensesEndpoint = '/api/Expenses';
  static String expenseByIdEndpoint(int id) => '$expensesEndpoint/$id';

  // Staff
  static const String staffEndpoint = '/api/Staff';
  static String staffToggleStatusEndpoint(String id) =>
      '$staffEndpoint/$id/toggle-status';
  static String staffPermissionsEndpoint(String id) =>
      '$staffEndpoint/$id/permissions';

  // Store
  static const String storeEndpoint = '/api/Store';

  static const Duration connectTimeout = Duration(seconds: 25);
  static const Duration receiveTimeout = Duration(seconds: 25);
  static const Duration sendTimeout = Duration(seconds: 25);
}
