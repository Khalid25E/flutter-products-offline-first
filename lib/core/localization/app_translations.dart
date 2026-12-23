import 'package:get/get.dart';

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
    'ar': _ar,
    'en': _en,
  };

  static const Map<String, String> _ar = {
    // App & General
    'app_name': 'كاشيرك',
    'app_tagline': 'إدارة المبيعات والمخزون بكل سهولة',
    'ok': 'حسناً',
    'cancel': 'إلغاء',
    'save': 'حفظ',
    'save_changes': 'حفظ التعديل',
    'retry': 'إعادة المحاولة',
    'success_title': 'تم بنجاح',
    'warning_title': 'تنبيه',
    'saved_locally_title': 'تم الحفظ محلياً',
    'copy': 'نسخ',
    'fill_now': 'تعبئة تلقائية',
    'copied_code': 'تم نسخ رمز التحقق.',
    'language_label': 'اللغة',
    'arabic': 'العربية',
    'english': 'English',
    'switch_to_en': 'EN',
    'switch_to_ar': 'عربي',
    'dark_mode': 'الوضع الداكن',
    'light_mode': 'الوضع الفاتح',
    'appearance': 'المظهر',
    'coming_soon_phase2': 'سيتم تفعيل هذه الشاشة في المرحلة القادمة.',
    'coming_soon_phase3': 'سيتم تفعيل نقطة البيع الكاملة قريباً.',

    // Connection Banner
    'offline_banner':
        'لا يوجد اتصال بالإنترنت — يتم الحفظ على الجهاز وستتم المزامنة تلقائياً عند عودة الاتصال',
    'reconnected_banner': 'تمت استعادة الاتصال بالإنترنت',

    // Roles & Store
    'role_owner': 'صاحب المتجر',
    'role_cashier': 'بائع',
    'store_label': 'المتجر',
    'currency_label': 'العملة',
    'account_section': 'معلومات الحساب',
    'preferences_section': 'التفضيلات',

    // Navigation Tabs
    'tab_home': 'الرئيسية',
    'tab_pos': 'نقطة البيع',
    'tab_inventory': 'المخزون',
    'tab_products': 'المنتجات',
    'tab_more': 'المزيد',
    'tab_invoices_settings': 'فواتيري والإعدادات',

    // Shell Placeholders
    'home_welcome_title': 'لوحة التحكم',
    'home_welcome_subtitle':
        'مرحباً بك في كاشيرك! ستظهر هنا مؤشرات المبيعات اليومية والأرباح والمنتجات الأكثر مبيعاً.',
    'pos_placeholder_title': 'نقطة البيع السريعة',
    'pos_placeholder_subtitle':
        'ستتمكن من هنا من مسح المنتجات بالباركود وإصدار الفواتير حتى بدون إنترنت.',
    'invoices_section_title': 'فواتيري الأخيرة',
    'invoices_placeholder_subtitle':
        'ستظهر هنا قائمة الفواتير الصادرة وحالة مزامنتها فور تفعيل نقطة البيع.',

    // Auth — Login
    'login_welcome': 'مرحباً بعودتك',
    'login_subtitle': 'سجّل دخولك لمتابعة إدارة متجرك بسهولة',
    'email_label': 'البريد الإلكتروني',
    'email_hint': 'أدخل بريدك الإلكتروني',
    'password_label': 'كلمة المرور',
    'password_hint': 'أدخل كلمة المرور',
    'show_password': 'إظهار كلمة المرور',
    'hide_password': 'إخفاء كلمة المرور',
    'forgot_password_link': 'نسيت كلمة المرور؟',
    'login_button': 'تسجيل الدخول',
    'no_account_question': 'ليس لديك حساب؟',
    'create_store_account_link': 'إنشاء حساب متجر جديد',
    'verify_email_required':
        'يرجى تأكيد بريدك الإلكتروني أولاً باستخدام رمز التحقق.',

    // Auth — Register
    'register_appbar': 'حساب متجر جديد',
    'register_title': 'إنشاء حساب متجر جديد',
    'register_subtitle': 'أدخل بياناتك وبيانات متجرك للبدء مع كاشيرك',
    'full_name_label': 'الاسم الكامل',
    'full_name_hint': 'أدخل اسمك الكامل',
    'store_name_label': 'اسم المتجر',
    'store_name_hint': 'مثال: متجر البركة',
    'confirm_password_label': 'تأكيد كلمة المرور',
    'confirm_password_hint': 'أعد كتابة كلمة المرور',
    'create_account_button': 'إنشاء الحساب',
    'have_account_question': 'لديك حساب بالفعل؟',
    'register_success_otp':
        'تم إنشاء الحساب بنجاح، أدخل رمز التحقق المرسل إلى بريدك الإلكتروني.',

    // Auth — Verify OTP
    'verify_otp_title': 'تأكيد الحساب',
    'verify_otp_subtitle': 'أدخل رمز التحقق المكوّن من 6 أرقام المرسل إلى',
    'verify_button': 'تأكيد الرمز',
    'resend_code_button': 'إعادة إرسال الرمز',
    'resend_in_seconds': 'إعادة الإرسال بعد @seconds ثانية',
    'otp_resent_success': 'تم إرسال رمز تحقق جديد إلى بريدك الإلكتروني.',
    'otp_verified_success': 'تم تأكيد حسابك بنجاح، يمكنك الآن تسجيل الدخول.',
    'trial_code_hint': 'رمز التحقق التجريبي:',
    'otp_incomplete_error': 'يرجى إدخال رمز التحقق المكوّن من 6 أرقام كاملاً.',

    // Auth — Forgot & Reset Password
    'forgot_password_title': 'استعادة كلمة المرور',
    'forgot_password_subtitle':
        'أدخل بريدك الإلكتروني المسجّل وسنرسل لك رمز تحقق لإعادة تعيين كلمة المرور.',
    'send_code_button': 'إرسال رمز التحقق',
    'forgot_code_sent': 'تم إرسال رمز التحقق إلى بريدك الإلكتروني.',
    'reset_password_title': 'تعيين كلمة مرور جديدة',
    'reset_password_subtitle':
        'أدخل رمز التحقق المكوّن من 6 أرقام ثم اختر كلمة مرور جديدة.',
    'new_password_label': 'كلمة المرور الجديدة',
    'new_password_hint': 'أدخل كلمة المرور الجديدة',
    'reset_password_button': 'حفظ كلمة المرور الجديدة',
    'reset_password_success':
        'تم تغيير كلمة المرور بنجاح، يمكنك الآن تسجيل الدخول.',

    // Validation Messages
    'val_full_name_required': 'يرجى إدخال الاسم الكامل.',
    'val_full_name_short': 'الاسم الكامل يجب أن يكون حرفين على الأقل.',
    'val_store_name_required': 'يرجى إدخال اسم المتجر.',
    'val_store_name_short': 'اسم المتجر يجب أن يكون حرفين على الأقل.',
    'val_email_required': 'يرجى إدخال البريد الإلكتروني.',
    'val_email_invalid': 'يرجى إدخال بريد إلكتروني صحيح.',
    'val_password_required': 'يرجى إدخال كلمة المرور.',
    'val_password_short': 'كلمة المرور يجب أن تتكون من 6 أحرف على الأقل.',
    'val_confirm_password_required': 'يرجى تأكيد كلمة المرور.',
    'val_passwords_mismatch': 'كلمتا المرور غير متطابقتين.',
    'val_product_name_required': 'يرجى إدخال اسم المنتج.',
    'val_product_name_short': 'اسم المنتج يجب أن يكون حرفين على الأقل.',
    'val_price_required': 'يرجى إدخال السعر.',
    'val_price_invalid': 'يرجى إدخال سعر صحيح أكبر من صفر.',

    // Products & Sync
    'products_title': 'المنتجات',
    'inventory_title': 'المخزون',
    'logout': 'تسجيل الخروج',
    'logout_confirm_message': 'هل أنت متأكد من رغبتك في تسجيل الخروج؟',
    'add_product': 'إضافة منتج',
    'add_product_title': 'إضافة منتج جديد',
    'edit_product_title': 'تعديل المنتج',
    'product_name_label': 'اسم المنتج',
    'product_name_hint': 'أدخل اسم المنتج',
    'price_label': 'السعر',
    'price_hint': '0',
    'price_prefix': 'السعر:',
    'edit': 'تعديل',
    'delete': 'حذف',
    'loading_products': 'جاري تحميل المنتجات...',
    'no_products_title': 'لا توجد منتجات حالياً',
    'no_products_subtitle': 'اضغط على زر الإضافة لإنشاء أول منتج',
    'no_products_cashier_subtitle': 'لم تتم إضافة منتجات في المتجر بعد',
    'stat_total': 'الإجمالي',
    'stat_synced': 'متزامن',
    'stat_pending': 'بانتظار المزامنة',
    'sync_button': 'مزامنة',
    'syncing_label': 'جاري المزامنة',
    'badge_synced': 'متزامن',
    'badge_pending_create': 'بانتظار الرفع',
    'badge_pending_update': 'بانتظار التحديث',
    'badge_pending_delete': 'بانتظار الحذف',
    'delete_product_title': 'حذف المنتج',
    'delete_product_choose': 'اختر طريقة حذف "@name":',
    'delete_local_title': 'إزالة من هذا الجهاز فقط',
    'delete_local_subtitle': 'سيُزال المنتج من هاتفك حالياً دون حذفه من الخادم.',
    'delete_permanent_title': 'حذف نهائي',
    'delete_permanent_subtitle': 'سيُحذف المنتج نهائياً من جهازك ومن الخادم.',
    'sync_offline_notice':
        'لا يوجد اتصال بالإنترنت حالياً، ستتم المزامنة تلقائياً عند عودة الاتصال.',
    'sync_success': 'تمت مزامنة المنتجات بنجاح',
    'sync_failed': 'تعذّر مزامنة المنتجات، يرجى المحاولة مرة أخرى.',
    'product_added_success': 'تمت إضافة المنتج بنجاح',
    'product_added_local':
        'تم حفظ المنتج على جهازك وستتم مزامنته تلقائياً عند توفر الاتصال',
    'product_add_failed': 'تعذّر إضافة المنتج، يرجى المحاولة مرة أخرى.',
    'product_updated_success': 'تم تحديث المنتج بنجاح',
    'product_updated_local':
        'تم حفظ التعديل على جهازك وستتم مزامنته تلقائياً عند توفر الاتصال',
    'product_update_failed': 'تعذّر تحديث المنتج، يرجى المحاولة مرة أخرى.',
    'product_removed_local': 'تمت إزالة المنتج من هذا الجهاز',
    'product_remove_local_failed':
        'تعذّرت إزالة المنتج من الجهاز، يرجى المحاولة مجدداً.',
    'product_deleted_permanent': 'تم حذف المنتج نهائياً بنجاح',
    'product_deleted_pending':
        'تمت إزالة المنتج وسيُحذف نهائياً من الخادم عند عودة الاتصال',
    'product_delete_failed': 'تعذّر حذف المنتج، يرجى المحاولة مرة أخرى.',

    // API Error Messages
    'err_network':
        'تعذّر الاتصال بالخادم، يرجى التحقق من اتصال الإنترنت ثم المحاولة مجدداً.',
    'err_timeout':
        'استغرق الاتصال وقتاً أطول من المعتاد، يرجى المحاولة مرة أخرى.',
    'err_server': 'حدث خلل مؤقت في الخدمة، يرجى المحاولة لاحقاً.',
    'err_invalid_credentials': 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
    'err_session_expired': 'انتهت جلستك، يرجى تسجيل الدخول مجدداً.',
    'err_invalid_input':
        'البيانات المدخلة غير صالحة، يرجى مراجعتها والمحاولة مجدداً.',
    'err_unexpected': 'حدث خطأ غير متوقع، يرجى المحاولة مرة أخرى.',
    'err_cancelled': 'تم إلغاء الطلب.',
    'err_certificate': 'تعذّر التحقق من أمان الاتصال، يرجى المحاولة لاحقاً.',
    'err_forbidden': 'ليس لديك صلاحية لتنفيذ هذه العملية.',
    'err_not_found': 'العنصر المطلوب غير موجود أو تم حذفه مسبقاً.',
    'err_duplicate_email': 'البريد الإلكتروني مستخدم مسبقاً.',
    'err_invalid_email': 'صيغة البريد الإلكتروني غير صحيحة.',
    'err_password_short': 'كلمة المرور قصيرة جداً، يرجى اختيار كلمة مرور أطول.',
    'err_password_special':
        'كلمة المرور يجب أن تحتوي على رمز خاص واحد على الأقل.',
    'err_password_digit': 'كلمة المرور يجب أن تحتوي على رقم واحد على الأقل.',
    'err_password_lower': 'كلمة المرور يجب أن تحتوي على حرف صغير واحد على الأقل.',
    'err_password_upper': 'كلمة المرور يجب أن تحتوي على حرف كبير واحد على الأقل.',
    'err_password_unique': 'كلمة المرور يجب أن تحتوي على أحرف متنوعة أكثر.',
    'err_invalid_code': 'رمز التحقق غير صحيح أو منتهي الصلاحية.',
    'err_locked_out':
        'تم قفل الحساب مؤقتاً لكثرة المحاولات، يرجى المحاولة لاحقاً.',
    'err_required_fields': 'يرجى تعبئة جميع الحقول المطلوبة.',
    'err_login_failed': 'تعذّر إتمام تسجيل الدخول، يرجى المحاولة مجدداً.',
    'err_register_failed': 'تعذّر إنشاء الحساب، يرجى المحاولة مرة أخرى.',
    'err_product_read_failed': 'تعذّر قراءة بيانات المنتج.',

    // Phase 2 — Inventory Upgraded, Categories & Barcode
    'search_products_hint': 'ابحث بالاسم أو الباركود',
    'scan_barcode': 'مسح الباركود',
    'barcode_label': 'الباركود',
    'barcode_hint': 'الباركود (اختياري)',
    'barcode_scanner_title': 'مسح الباركود',
    'barcode_scanner_hint': 'وجّه الكاميرا نحو الرمز الشريطي للمنتج',
    'toggle_flash': 'المصباح',
    'switch_camera': 'تبديل الكاميرا',
    'all_categories': 'الكل',
    'low_stock_only': 'النواقص فقط',
    'low_stock_badge': 'مخزون منخفض',
    'no_category': 'بدون قسم',
    'category_label': 'القسم',
    'sale_price_label': 'سعر البيع',
    'cost_price_label': 'سعر الشراء',
    'cost_price_hint': '0',
    'stock_quantity_label': 'الكمية',
    'stock_quantity_hint': '0',
    'min_stock_alert_label': 'حد التنبيه',
    'min_stock_alert_hint': '5',
    'quantity_prefix': 'المتوفر:',
    'cost_prefix': 'الشراء:',
    'val_cost_price_invalid': 'يرجى إدخال سعر شراء صحيح (صفر أو أكثر).',
    'val_quantity_invalid': 'يرجى إدخال كمية صحيحة (صفر أو أكثر).',
    'val_min_stock_invalid': 'يرجى إدخال حد تنبيه صحيح (صفر أو أكثر).',
    'no_search_results': 'لا توجد منتجات مطابقة لبحثك',
    'no_search_results_subtitle': 'جرّب تعديل كلمات البحث أو اختيار قسم آخر',

    // Categories
    'categories_title': 'الأقسام',
    'manage_categories': 'إدارة الأقسام',
    'add_category': 'إضافة قسم',
    'add_category_title': 'إضافة قسم جديد',
    'edit_category_title': 'تعديل القسم',
    'category_name_label': 'اسم القسم',
    'category_name_hint': 'مثال: مشروبات، إلكترونيات',
    'val_category_name_required': 'يرجى إدخال اسم القسم.',
    'val_category_name_short': 'اسم القسم يجب أن يكون حرفين على الأقل.',
    'no_categories_title': 'لا توجد أقسام حالياً',
    'no_categories_subtitle': 'أضف أقساماً لتنظيم منتجات متجرك بسهولة',
    'category_added_success': 'تمت إضافة القسم بنجاح',
    'category_added_local':
        'تم حفظ القسم على جهازك وستتم مزامنته تلقائياً عند توفر الاتصال',
    'category_updated_success': 'تم تحديث القسم بنجاح',
    'category_updated_local':
        'تم حفظ تعديل القسم على جهازك وستتم مزامنته تلقائياً عند توفر الاتصال',
    'category_deleted_success': 'تم حذف القسم بنجاح',
    'category_deleted_pending':
        'تم إخفاء القسم وسيُحذف عند عودة الاتصال',
    'delete_category_title': 'حذف القسم',
    'delete_category_confirm': 'هل أنت متأكد من حذف قسم "@name"؟',

    // Dashboard & Accounting
    'dashboard_title': 'لوحة التحكم',
    'today_sales': 'مبيعات اليوم',
    'today_net_profit': 'صافي الربح الحقيقي',
    'today_invoices_count': '@count فاتورة اليوم',
    'unpaid_debts': 'الديون غير المسددة',
    'unpaid_debts_count': '@count فاتورة آجلة',
    'today_expenses': 'مصاريف اليوم',
    'month_purchases': 'مشتريات الشهر',
    'low_stock_items': 'النواقص',
    'low_stock_tap_hint': 'اضغط للعرض',
    'last_7_days_sales': 'مبيعات آخر 7 أيام',
    'top_selling_products': 'أكثر المنتجات مبيعاً',
    'sold_units': 'بيع @count قطعة',
    'no_sales_chart_data': 'لا توجد بيانات مبيعات للأيام السبعة الأخيرة بعد',
    'no_top_products_yet': 'لم تُسجّل مبيعات بعد لعرض الأكثر مبيعاً',
    'showing_cached_summary': 'يتم عرض آخر ملخص محفوظ على الجهاز',
    'low_stock_sheet_title': 'المنتجات منخفضة المخزون',
    'no_low_stock_items': 'ممتاز! جميع المنتجات متوفرة بكميات كافية.',
    'min_alert_prefix': 'حد التنبيه:',
    'after_expenses_hint': 'بعد خصم المصاريف',

    // Notifications
    'notifications_title': 'مركز الإشعارات',
    'mark_all_read': 'تحديد الكل كمقروء',
    'clear_notifications': 'مسح الكل',
    'clear_notifications_confirm': 'هل تريد مسح جميع الإشعارات؟',
    'no_notifications_title': 'لا توجد إشعارات حالياً',
    'no_notifications_subtitle':
        'ستظهر هنا تنبيهات انخفاض المخزون وإشعارات اكتمال المزامنة',
    'notif_low_stock_title': 'تنبيه انخفاض المخزون',
    'notif_low_stock_body':
        'المنتج "@name" وصل إلى كمية منخفضة (@qty متبقي).',
    'notif_sync_complete_title': 'اكتملت المزامنة',
    'notif_sync_complete_body':
        'تمت مزامنة @count من التغييرات المعلّقة مع المتجر بنجاح.',

    // Phase 3 — POS, Invoices, Debts & PDF
    'pos_search_hint': 'ابحث بالاسم أو الباركود',
    'clear_cart': 'تفريغ السلة',
    'cart_title': 'سلة المبيعات',
    'cart_items_count': '@count أصناف في السلة',
    'review_and_checkout': 'مراجعة وإصدار',
    'discount_optional_label': 'خصم (اختياري)',
    'discount_label': 'الخصم',
    'subtotal_label': 'المجموع الفرعي',
    'final_total_label': 'الإجمالي النهائي',
    'payment_method_label': 'طريقة الدفع',
    'payment_cash': 'نقدي',
    'payment_credit': 'آجل (دين)',
    'payment_status_label': 'حالة السداد',
    'status_paid': 'مسددة',
    'status_unpaid_debt': 'غير مسددة',
    'customer_name_label': 'اسم العميل',
    'customer_name_hint': 'أدخل اسم العميل للفاتورة الآجلة',
    'val_customer_name_required': 'يرجى إدخال اسم العميل للبيع بالآجل.',
    'issue_invoice_button': 'إصدار الفاتورة',
    'invoice_issue_failed': 'تعذّر إصدار الفاتورة، يرجى المحاولة مرة أخرى.',
    'barcode_product_not_found': 'لم يتم العثور على منتج مطابق لهذا الباركود.',
    'receipt_title': 'إيصال الفاتورة',
    'invoice_issued_success': 'تم إصدار الفاتورة بنجاح',
    'invoice_saved_offline_notice':
        'تم حفظ الفاتورة على الجهاز وستُرفع تلقائياً عند عودة الاتصال.',
    'invoice_label': 'فاتورة',
    'date_label': 'التاريخ',
    'cashier_label': 'البائع',
    'qty_short': 'الكمية',
    'line_total_label': 'المجموع',
    'receipt_thank_you': 'شكرا لتعاملكم معنا!',
    'share_invoice_pdf': 'مشاركة الفاتورة (PDF)',
    'pdf_share_failed': 'تعذّر تجهيز ملف الفاتورة، يرجى المحاولة مجدداً.',
    'new_sale_button': 'بيع جديد',
    'invoices_and_debts_title': 'سجل الفواتير والديون',
    'unpaid_debts_tab': 'الديون غير المسددة',
    'date_all': 'الكل',
    'date_today': 'اليوم',
    'date_last7': 'آخر 7 أيام',
    'no_invoices_found': 'لا توجد فواتير مطابقة حالياً',
    'no_invoices_subtitle':
        'ستظهر الفواتير هنا تلقائياً بعد إتمام أول عملية بيع من نقطة البيع.',
    'exit_app_title': 'تأكيد الخروج',
    'exit_app_message': 'هل تريد الخروج من تطبيق كاشيرك؟',
    'exit_app_button': 'خروج',
    'out_of_stock_badge': 'نفد المخزون',
    'out_of_stock_error': 'هذا المنتج غير متوفر في المخزون حالياً',
    'max_stock_reached_error':
        'لا يمكن تجاوز الكمية المتوفرة في المخزون (@qty)',
    'custom_date_range': 'فترة مخصصة',
    'select_date_range_help': 'اختر الفترة الزمنية',
    'invoice_profit_label': 'الربح',
    'mark_paid_button': 'تم السداد',
    'mark_paid_title': 'تأكيد سداد الدين',
    'mark_paid_confirm':
        'هل تم استلام مبلغ @amount للفاتورة @number وتأكيد سدادها؟',
    'invoice_marked_paid_success': 'تم تحويل الفاتورة إلى مسددة بنجاح.',
    'invoices_synced_success': 'تمت مزامنة الفواتير بنجاح.',

    // Phase 3 — Purchases & Expenses
    'purchases_title': 'المشتريات وتوريد البضاعة',
    'add_purchase': 'فاتورة شراء',
    'add_purchase_title': 'إضافة فاتورة شراء جديدة',
    'supplier_name_label': 'اسم المورّد',
    'supplier_name_hint': 'أدخل اسم المورّد أو الشركة',
    'val_supplier_required': 'يرجى إدخال اسم المورّد.',
    'notes_optional_label': 'ملاحظات (اختياري)',
    'purchase_add_item_section': 'الأصناف المورّدة',
    'select_product_label': 'اختر منتجاً من المخزون',
    'custom_item_option': 'صنف جديد / مخصص',
    'purchase_items_required': 'يرجى إضافة صنف واحد على الأقل للفاتورة.',
    'purchase_added_success': 'تم تسجيل فاتورة الشراء وتحديث المخزون بنجاح.',
    'purchase_deleted_success': 'تم حذف فاتورة الشراء بنجاح.',
    'delete_purchase_title': 'حذف فاتورة الشراء',
    'delete_purchase_confirm': 'هل أنت متأكد من حذف فاتورة الشراء هذه؟',
    'no_purchases_title': 'لا توجد فواتير مشتريات بعد',
    'no_purchases_subtitle': 'أضف فواتير التوريد لتحديث مخزونك تلقائياً',
    'expenses_title': 'المصاريف اليومية',
    'add_expense': 'إضافة مصروف',
    'add_expense_title': 'تسجيل مصروف جديد',
    'expense_title_label': 'بند المصروف',
    'expense_title_hint': 'مثال: إيجار، كهرباء، توصيل',
    'val_expense_title_required': 'يرجى إدخال بند المصروف.',
    'amount_label': 'المبلغ',
    'val_amount_invalid': 'يرجى إدخال مبلغ صحيح أكبر من صفر.',
    'expense_category_optional': 'تصنيف المصروف (اختياري)',
    'expense_added_success': 'تم تسجيل المصروف بنجاح.',
    'expense_deleted_success': 'تم حذف المصروف بنجاح.',
    'delete_expense_title': 'حذف المصروف',
    'delete_expense_confirm': 'هل أنت متأكد من حذف مصروف "@title"؟',
    'no_expenses_title': 'لا توجد مصاريف مسجّلة بعد',
    'no_expenses_subtitle': 'سجّل مصاريفك اليومية لمتابعة صافي الربح الحقيقي',

    // Phase 3 — Staff & 5 Flexible Permissions
    'staff_title': 'إدارة البائعين',
    'add_staff': 'إضافة بائع',
    'add_staff_title': 'إضافة بائع جديد',
    'no_staff_title': 'لا يوجد بائعون مسجّلون بعد',
    'no_staff_subtitle': 'أضف بائعين لمتجرك وحدد صلاحيات كل بائع بمرونة',
    'staff_active': 'نشط',
    'staff_inactive': 'موقوف',
    'activate_staff': 'تفعيل الحساب',
    'deactivate_staff': 'إيقاف الحساب',
    'edit_permissions_button': 'تعديل الصلاحيات',
    'edit_permissions_title': 'صلاحيات @name',
    'staff_permissions_section': 'صلاحيات البائع',
    'perm_give_discount': 'السماح بمنح خصم في الفواتير',
    'perm_sell_on_credit': 'السماح بالبيع بالآجل وتسديد الديون',
    'perm_manage_products': 'السماح بإضافة وتعديل المنتجات',
    'perm_view_cost_profit': 'السماح برؤية أسعار الشراء والأرباح',
    'perm_view_all_invoices': 'السماح برؤية جميع فواتير المتجر',
    'staff_added_success': 'تم إضافة البائع بنجاح.',
    'staff_status_updated': 'تم تحديث حالة حساب البائع بنجاح.',
    'staff_permissions_updated': 'تم تحديث صلاحيات البائع بنجاح.',

    // Phase 3 — Settings, Store Edit, Password & Account Deletion
    'management_section': 'إدارة المتجر',
    'manual_sync_title': 'مزامنة البيانات الآن',
    'manual_sync_subtitle': 'تحديث المنتجات والأقسام والفواتير مع المتجر',
    'edit_store_settings': 'تعديل اسم المتجر والعملة',
    'store_updated_success': 'تم تحديث بيانات المتجر بنجاح.',
    'change_password_title': 'تغيير كلمة المرور',
    'current_password_label': 'كلمة المرور الحالية',
    'password_changed_success': 'تم تغيير كلمة المرور بنجاح.',
    'delete_account_button': 'حذف الحساب والمتجر نهائياً',
    'delete_account_title': 'حذف الحساب والمتجر نهائياً',
    'delete_account_warning':
        'تحذير: سيؤدي هذا الإجراء إلى حذف حسابك ومتجرك وجميع المنتجات والفواتير بشكل نهائي لا يمكن التراجع عنه. يرجى إدخال كلمة المرور للتأكيد.',
    'confirm_with_password_label': 'أدخل كلمة المرور للتأكيد',
    'confirm_delete_account': 'تأكيد الحذف النهائي',
    'account_deleted_success': 'تم حذف الحساب والمتجر نهائياً.',

    // v2.0 — Financial Reports
    'financial_reports_title': 'التقارير المالية',
    'reports_shortcut_label': 'التقارير',
    'report_this_month': 'هذا الشهر',
    'report_period_label': 'الفترة',
    'report_generated_at': 'تاريخ الإصدار',
    'report_summary_section': 'الملخص المالي',
    'report_total_sales': 'إجمالي المبيعات',
    'report_cash_sales': 'المبيعات النقدية',
    'report_credit_sales': 'المبيعات الآجلة',
    'report_invoices_count_short': '@count فاتورة',
    'report_sales_profit': 'أرباح المبيعات',
    'report_operating_expenses': 'المصاريف التشغيلية',
    'report_real_net_profit': 'صافي الربح الحقيقي',
    'report_net_profit_formula': 'أرباح المبيعات (@profit) - المصاريف (@expenses)',
    'report_period_purchases': 'مشتريات الفترة',
    'report_unpaid_debts': 'الديون غير المسددة',
    'report_records_count': '@count عملية',
    'report_top_products_section': 'أكثر المنتجات مبيعاً في الفترة',
    'report_no_top_products': 'لا توجد مبيعات منتجات في هذه الفترة.',
    'report_revenue_col': 'المبيعات',
    'report_expenses_summary_section': 'ملخص المصاريف',
    'report_no_expenses': 'لا توجد مصاريف مسجلة في هذه الفترة.',
    'report_expense_item_col': 'البند / التصنيف',
    'report_count_col': 'العدد',
    'report_general_expense': 'مصروف عام',
    'report_empty_title': 'لا توجد بيانات مالية لهذه الفترة',
    'report_empty_subtitle':
        'جرّب اختيار فترة زمنية أخرى أو ابدأ بتسجيل المبيعات والمصاريف.',
    'report_offline_notice':
        'أنت غير متصل بالإنترنت حالياً؛ يتم عرض الفواتير المحفوظة على جهازك فقط. اتصل بالإنترنت لعرض التقرير المالي الكامل.',
    'report_offline_empty':
        'يرجى الاتصال بالإنترنت لعرض التقرير المالي الشامل.',
    'export_share_report_pdf': 'تصدير ومشاركة التقرير (PDF)',
    'report_pdf_export_failed':
        'تعذر إنشاء ملف التقرير المالي حالياً. يرجى المحاولة مرة أخرى.',

    // v2.0 Batch 2 — Live Permissions, Customers, Partial Payments, WhatsApp & Returns
    'account_disabled_error': 'تم إيقاف حسابك من قبل صاحب المتجر.',
    'customers_and_debts_title': 'العملاء والديون',
    'add_customer': 'إضافة عميل',
    'add_customer_title': 'إضافة عميل جديد',
    'edit_customer_title': 'تعديل بيانات العميل',
    'search_customers_hint': 'ابحث باسم العميل أو رقم الهاتف...',
    'only_with_debt_filter': 'عليه دين فقط',
    'customer_total_credit_label': 'إجمالي الآجل',
    'customer_total_paid_label': 'المسدّد',
    'customer_remaining_label': 'المتبقي',
    'customer_no_debt_badge': 'لا يوجد دين',
    'customer_phone_label': 'رقم الهاتف (اختياري)',
    'customer_phone_hint': 'مثال: 967771234567',
    'val_customer_name_short': 'يرجى إدخال اسم العميل (حرفان على الأقل).',
    'no_customers_title': 'لا يوجد عملاء بعد',
    'no_customers_subtitle':
        'أضف عملاءك لمتابعة الديون والدفعات الجزئية وإرسال تذكيرات السداد بسهولة',
    'customers_offline_notice':
        'يرجى الاتصال بالإنترنت لإدارة دفتر العملاء والدفعات.',
    'customer_added_success': 'تم إضافة العميل بنجاح.',
    'customer_updated_success': 'تم تحديث بيانات العميل بنجاح.',
    'customer_deleted_success': 'تم حذف العميل بنجاح.',
    'delete_customer_title': 'حذف العميل',
    'delete_customer_confirm': 'هل أنت متأكد من حذف العميل "@name"؟',
    'customer_statement_title': 'كشف حساب العميل',
    'customer_credit_invoices_section': 'الفواتير الآجلة',
    'customer_no_credit_invoices': 'لا توجد فواتير آجلة لهذا العميل بعد.',
    'customer_payments_history_section': 'سجل دفعات السداد',
    'customer_no_payments': 'لا توجد دفعات سداد مسجلة بعد.',
    'record_payment_button': 'تسجيل دفعة سداد',
    'record_payment_title': 'تسجيل دفعة سداد جديدة',
    'payment_amount_label': 'مبلغ السداد',
    'payment_invoice_optional_label': 'تخصيص لفاتورة محددة (اختياري)',
    'payment_general_account_option': 'سداد عام من رصيد العميل',
    'pay_full_amount_chip': 'كامل المبلغ',
    'val_payment_exceeds_debt': 'لا يمكن أن يتجاوز مبلغ السداد الرصيد المتبقي.',
    'payment_recorded_success': 'تم تسجيل دفعة السداد وتحديث الحساب بنجاح.',
    'whatsapp_reminder_button': 'تذكير واتساب',
    'whatsapp_add_phone_first':
        'لا يوجد رقم هاتف مسجل لهذا العميل. يرجى تعديل بيانات العميل وإضافة رقم الهاتف أولاً.',
    'whatsapp_open_failed': 'تعذر فتح تطبيق واتساب على هذا الجهاز.',
    'whatsapp_reminder_message':
        'مرحباً @customer، تحية طيبة من @store. نود تذكيرك بلطف بأن الرصيد المتبقي على حسابك هو @amount. نشكرك لتعاملك معنا!',
    'pick_customer_button': 'اختيار عميل من الدفتر',
    'linked_customer_hint': 'مرتبط بالعميل: @name',
    'return_status_partial': 'مرتجع جزئي',
    'return_status_full': 'مرتجع بالكامل',
    'invoice_paid_remaining_label': 'المسدّد: @paid / المتبقي: @remaining',
    'return_items_button': 'إرجاع أصناف',
    'return_items_title': 'إرجاع أصناف من الفاتورة',
    'returnable_max_hint': 'المتاح للإرجاع: @max',
    'returned_qty_hint': 'تم إرجاع @count',
    'returned_amount_label': 'قيمة المرتجع',
    'return_reason_optional_label': 'سبب الإرجاع (اختياري)',
    'return_reason_hint': 'مثال: استبدال أو تلف الصنف',
    'return_estimated_refund_label': 'إجمالي قيمة المرتجع',
    'confirm_return_button': 'تأكيد الإرجاع',
    'return_select_items_error': 'يرجى تحديد كمية لصنف واحد على الأقل للإرجاع.',
    'invoice_return_success': 'تم إرجاع الأصناف وتحديث المخزون والفاتورة بنجاح.',

    // v3.0 Batch 3A — Shifts, Expiry Dates, Multi-Unit & Offline Purchases/Expenses
    'shifts_title': 'الورديات والصندوق',
    'shift_label': 'وردية',
    'shift_no_open_title': 'لا توجد وردية مفتوحة حالياً',
    'shift_no_open_subtitle':
        'افتح وردية جديدة لتسجيل الرصيد الافتتاحي ومتابعة حركة الصندوق ومطابقة الجرد عند الإقفال.',
    'open_new_shift_button': 'فتح وردية جديدة',
    'shift_open_badge': 'وردية مفتوحة',
    'shift_opening_balance': 'الرصيد الافتتاحي',
    'shift_debt_collections': 'تحصيل الديون',
    'shift_cash_refunds': 'المرتجعات النقدية',
    'shift_expected_cash': 'الرصيد المتوقع في الدرج',
    'shift_actual_cash': 'المبلغ الفعلي في الدرج',
    'shift_difference_label': 'الفرق (المطابقة)',
    'close_shift_z_report_button': 'إقفال الصندوق (تقرير Z)',
    'confirm_close_shift_button': 'تأكيد إقفال الصندوق',
    'shift_z_report_result_title': 'نتيجة إقفال الصندوق',
    'shift_status_balanced': 'مطابق تماماً',
    'shift_status_surplus': 'زيادة في الصندوق',
    'shift_status_shortage': 'عجز في الصندوق',
    'shift_history_section': 'سجل الورديات السابقة',
    'shift_no_history': 'لا توجد ورديات مغلقة في هذه الفترة بعد.',
    'shifts_offline_notice': 'يرجى الاتصال بالإنترنت لإدارة الورديات وإقفال الصندوق.',
    'shift_opened_success': 'تم فتح الوردية بنجاح.',
    'shift_closed_success': 'تم إقفال الصندوق وحفظ التقرير بنجاح.',
    'val_opening_balance_invalid': 'يرجى إدخال رصيد افتتاحي صحيح (صفر أو أكثر).',
    'val_actual_cash_invalid': 'يرجى إدخال المبلغ الفعلي بشكل صحيح (صفر أو أكثر).',

    'expiry_date_optional_label': 'تاريخ الانتهاء (اختياري)',
    'expiry_date_pick_hint': 'اضغط لاختيار تاريخ الانتهاء',
    'expiring_soon_filter': 'قريبة الانتهاء',
    'expiring_soon_title': 'قريبة الانتهاء',
    'expiring_soon_sheet_title': 'منتجات قريبة الانتهاء أو منتهية',
    'no_expiring_soon_items': 'ممتاز! لا توجد منتجات منتهية أو قريبة الانتهاء.',
    'product_expired_badge': 'منتهي الصلاحية',
    'product_expiring_days_badge': 'ينتهي خلال @days يوم',
    'units_section_title': 'الوحدات (مثل حبة / كرتون)',
    'base_unit_name_label': 'الوحدة الصغرى',
    'base_unit_name_hint': 'حبة',
    'secondary_unit_name_label': 'الوحدة الكبرى',
    'secondary_unit_name_hint': 'كرتون',
    'secondary_unit_factor_label': 'عدد الوحدات',
    'secondary_unit_price_label': 'سعر الكبرى',
    'val_secondary_factor_invalid': 'يجب أن يكون العدد أكبر من 1.',
    'unit_base_default': 'حبة',

    'purchase_saved_offline':
        'تم حفظ فاتورة المشتريات وتحديث المخزون على جهازك، وستُرفع تلقائياً عند عودة الإنترنت.',
    'expense_saved_offline':
        'تم حفظ المصروف على جهازك وسيُرفع تلقائياً عند عودة الإنترنت.',

    // v3.0 Batch 3B — Thermal Printer, Excel Export & Tablet POS Split View
    'thermal_printer_title': 'الطابعة الحرارية',
    'thermal_print_button': 'طباعة حرارية',
    'printer_paper_width_title': 'عرض ورق الطباعة',
    'printer_paper_58mm': '58 ملم (صغير)',
    'printer_paper_80mm': '80 ملم (عريض)',
    'printer_default_section': 'الطابعة الافتراضية',
    'printer_remove_default': 'إزالة',
    'printer_none_selected':
        'لم يتم اختيار طابعة افتراضية بعد. اضغط على «تحديث» لاختيار طابعتك المقترنة بالبلوتوث.',
    'printer_paired_section': 'الطابعات المقترنة عبر البلوتوث',
    'printer_refresh_devices': 'تحديث',
    'printer_scan_hint':
        'تأكد من إقران الطابعة الحرارية من إعدادات البلوتوث في جهازك ثم اضغط على «تحديث».',
    'printer_choose_button': 'اختيار',
    'printer_selected_badge': 'مختارة',
    'printer_test_receipt_button': 'طباعة إيصال تجريبي',
    'printer_test_sample_item': 'منتج تجريبي للطباعة',
    'printer_saved_success': 'تم حفظ الطابعة "@name" كطابعة افتراضية بنجاح.',
    'printer_print_success': 'تم إرسال الإيصال إلى الطابعة بنجاح.',
    'printer_select_first_notice':
        'يرجى اختيار طابعة حرارية افتراضية أولاً من شاشة الطابعة.',
    'printer_permission_denied':
        'يرجى منح إذن البلوتوث للتمكن من الاتصال بالطابعة الحرارية.',
    'printer_bluetooth_off':
        'البلوتوث متوقف حالياً. يرجى تشغيل البلوتوث والمحاولة مرة أخرى.',
    'printer_no_paired_devices':
        'لم يتم العثور على طابعات مقترنة. قم بإقران الطابعة من إعدادات الجهاز أولاً.',
    'printer_connection_failed':
        'تعذر الاتصال بالطابعة. تأكد من تشغيل الطابعة وقربها من الجهاز.',
    'printer_print_failed': 'تعذر إتمام الطباعة. يرجى المحاولة مرة أخرى.',

    'export_report_pdf': 'تصدير PDF',
    'export_report_excel': 'تصدير Excel',
    'report_excel_metric_col': 'البند المالي',
    'report_excel_value_col': 'القيمة',
    'report_excel_invoices_count': 'عدد الفواتير',
    'report_excel_export_failed':
        'تعذر إنشاء ملف Excel حالياً. يرجى المحاولة مرة أخرى.',

    'pos_cart_empty_hint':
        'اضغط على أي منتج من القائمة لإضافته فوراً إلى سلة البيع.',
    'purchase_new_product_btn': 'منتج جديد',
    'purchase_add_item_btn': 'إضافة',
    'quick_add_product_title': 'إضافة منتج سريع للمخزون',
    'quick_add_product_subtitle':
        'سيُحفظ المنتج في المخزون بكمية 0 ويُختار تلقائياً داخل فاتورة الشراء.',

    // Mobile Phone + Country Code & SMS / Email Fallback OTP
    'select_country_code_title': 'اختر رمز الدولة',
    'mobile_number_label': 'رقم الجوال',
    'mobile_number_hint': 'أدخل رقم الجوال',
    'val_phone_required': 'يرجى إدخال رقم الجوال.',
    'val_yemen_phone_invalid':
        'أدخل رقماً يمنياً صحيحاً من 9 أرقام يبدأ بـ 77 أو 78 أو 71 أو 73 أو 70',
    'val_intl_phone_invalid':
        'أدخل رقم جوال صحيحاً يتكون من 8 إلى 12 رقماً.',
    'register_success_otp_sms':
        'تم إنشاء الحساب! أدخل رمز التحقق المرسل برسالة نصية إلى جوالك.',
    'verify_otp_subtitle_sms':
        'أدخل رمز التحقق المكوّن من 6 أرقام المرسل برسالة SMS إلى الرقم',
    'otp_fallback_to_email_button':
        'لم يصلك SMS؟ أرسل الرمز إلى البريد الإلكتروني',
    'otp_resent_sms_success': 'تم إعادة إرسال رمز التحقق برسالة SMS إلى جوالك.',
    'otp_resent_email_fallback_success':
        'تم إرسال رمز التحقق إلى بريدك الإلكتروني بنجاح.',
    'err_too_many_requests':
        'تم إرسال محاولات كثيرة مؤقتاً. يرجى الانتظار قليلاً ثم المحاولة مجدداً.',
    'err_too_many_requests_wait':
        'يرجى الانتظار @seconds ثانية قبل إعادة المحاولة.',

    // Splash & Onboarding
    'onboarding_skip': 'تخطي',
    'onboarding_next': 'التالي',
    'onboarding_get_started': 'ابدأ الآن',
    'onboarding_slide1_title': 'بيع أسرع.. حتى بدون إنترنت',
    'onboarding_slide1_subtitle':
        'امسح الباركود، أنشئ الفواتير، وأدر مخزونك وتواريخ الصلاحية بسهولة مع مزامنة تلقائية فور عودة الإنترنت.',
    'onboarding_slide2_title': 'دفتر الديون والطباعة في جيبك',
    'onboarding_slide2_subtitle':
        'تابع مبيعات الآجل والسداد الجزئي، ذكّر عملاءك عبر واتساب بضغطة زر، واطبع إيصالاتك عبر الطابعة الحرارية بالبلوتوث.',
    'onboarding_slide3_title': 'أرباحك ووردياتك تحت سيطرتك',
    'onboarding_slide3_subtitle':
        'راقب أرباحك ومصاريفك، صدّر تقارير PDF وExcel، وأدر ورديات الصندوق وصلاحيات الكاشيرات بدقة وأمان.',

    // Legal (Privacy Policy & Terms of Use) & Support
    'legal_title': 'الخصوصية وشروط الاستخدام',
    'privacy_policy_tab': 'سياسة الخصوصية',
    'terms_of_use_tab': 'شروط الاستخدام',
    'agree_terms_prefix': 'أوافق على ',
    'agree_terms_and': ' و',
    'privacy_policy_link': 'سياسة الخصوصية',
    'terms_of_use_link': 'شروط الاستخدام',
    'about_support_section': 'حول التطبيق والدعم',
    'legal_menu_title': 'سياسة الخصوصية وشروط الاستخدام',
    'contact_support_title': 'تواصل مع الدعم الفني',
    'support_email_subject': 'دعم فني - تطبيق كاشيرك',
    'support_email_copied': 'تم نسخ بريد الدعم الفني: @email',
    'contact_support_button': 'راسلنا عبر البريد الإلكتروني',

    'privacy_s1_title': 'البيانات التي نجمعها لتشغيل متجرك',
    'privacy_s1_body':
        'يحفظ تطبيق كاشيرك البيانات التي تدخلها بنفسك لإدارة نشاطك التجاري: بيانات الحساب والمتجر، المنتجات والأقسام وتواريخ الصلاحية، فواتير المبيعات والمرتجعات، المشتريات والمصاريف، دفتر العملاء والديون وسجل الدفعات، الورديات، وصلاحيات الموظفين.',
    'privacy_s2_title': 'الأذونات والغرض منها',
    'privacy_s2_body':
        '• الكاميرا: لمسح باركود المنتجات فقط دون حفظ أي صور أو مقاطع.\n• البلوتوث: للاتصال بالطابعات الحرارية (58 ملم / 80 ملم) لطباعة الإيصالات فقط.\n• الإشعارات: لتنبيهك بانخفاض المخزون وقرب انتهاء الصلاحية واكتمال المزامنة.\n• المشاركة: لتصدير التقارير (PDF وExcel) أو فتح محادثة واتساب بطلبك المباشر دون الوصول لجهات الاتصال في هاتفك.',
    'privacy_s3_title': 'العمل بدون إنترنت والمزامنة السحابية',
    'privacy_s3_body':
        'يحفظ التطبيق نسخة آمنة من بيانات متجرك على جهازك لتتمكن من البيع وإدارة المخزون دون انقطاع عند ضعف أو انقطاع الإنترنت، ثم يزامن العمليات تلقائياً مع حساب متجرك فور توفر الاتصال.',
    'privacy_s4_title': 'رموز التحقق والخصوصية الإعلانية',
    'privacy_s4_body':
        'تُستخدم رسائل التحقق (عبر الرسائل النصية أو البريد الإلكتروني) لحماية حسابك وتأكيد هويتك فقط. نحن لا نبيع بيانات متجرك أو عملائك ولا نشاركها مع أي جهات إعلانية أو تسويقية.',
    'privacy_s5_title': 'حذف الحساب والبيانات نهائياً',
    'privacy_s5_body':
        'يمكن لصاحب المتجر في أي وقت حذف حسابه ومتجره وكامل بياناته نهائياً من داخل التطبيق عبر: الإعدادات ← حذف الحساب والمتجر نهائياً، مع الإبقاء فقط على تفضيلات اللغة والمظهر على الجهاز.',
    'privacy_s6_title': 'التواصل مع الدعم الفني',
    'privacy_s6_body':
        'لأي استفسار حول خصوصيتك أو للمساعدة الفنية، يسعدنا تواصلك معنا عبر البريد الإلكتروني الرسمي:',

    'terms_s1_title': 'طبيعة الخدمة',
    'terms_s1_body':
        'يُقدَّم تطبيق كاشيرك كأداة تقنية مساعدة لإدارة المبيعات ونقطة البيع والمخزون والحسابات اليومية للمتاجر، ولا يُعد بديلاً عن الاستشارة المحاسبية أو القانونية أو الضريبية الرسمية.',
    'terms_s2_title': 'مسؤولية صاحب المتجر والموظفين',
    'terms_s2_body':
        'يتحمل صاحب المتجر مسؤولية الحفاظ على سرية كلمة المرور ومراجعة صلاحيات الكاشيرات والموظفين المضافين في متجره، بما في ذلك صلاحيات الخصم والبيع الآجل وإدارة المنتجات.',
    'terms_s3_title': 'المزامنة الدورية للعمليات المحلية',
    'terms_s3_body':
        'رغم دعم العمل دون إنترنت، تقع على المستخدم مسؤولية الاتصال بالإنترنت بشكل دوري لإتمام مزامنة الفواتير والمشتريات والمصاريف المحفوظة على الجهاز وتجنب فقدانها عند تغيير أو تهيئة الهاتف.',
    'terms_s4_title': 'الاستخدام العادل ورموز التحقق',
    'terms_s4_body':
        'يُشترط استخدام التطبيق في الأغراض التجارية المشروعة فقط، ويُمنع إساءة استخدام خدمة إرسال رموز التحقق أو إرسال طلبات متكررة بشكل غير طبيعي.',
    'terms_s5_title': 'حذف الحساب وتحديث الشروط',
    'terms_s5_body':
        'يحق لك التوقف عن استخدام التطبيق أو حذف حسابك نهائياً في أي وقت من الإعدادات. قد نقوم بتحديث هذه الشروط مستقبلاً لتحسين الخدمة وسيتاح أحدث إصدار منها دائماً داخل هذه الشاشة.',

    // UX Polish — Share Receipt, Quick Quantity, Quick Discount, Offline Customers
    'share_receipt_button': 'مشاركة الإيصال',
    'quick_qty_dialog_title': 'تعديل الكمية',
    'quick_qty_input_label': 'الكمية المطلوبة',
    'quick_qty_max_hint': 'الحد الأقصى المتاح: @max',
    'val_quick_qty_invalid': 'أدخل كمية صحيحة أكبر من صفر.',
    'quick_discount_5': 'خصم 5%',
    'quick_discount_10': 'خصم 10%',
    'clear_discount_chip': 'بدون خصم',
    'discount_exceeds_subtotal_error':
        'لا يمكن أن يتجاوز الخصم قيمة الإجمالي الفرعي.',
    'customers_cached_offline_hint':
        'عرض نسخة دفتر العملاء المحفوظة على الجهاز (دون إنترنت).',

    // POS Final Polish — Cash Change, Hold Cart, Continuous Scan
    'cash_received_optional_label': 'المبلغ المستلم من العميل (اختياري)',
    'cash_exact_chip': 'مطابق',
    'cash_change_due_label': 'الباقي للعميل: @amount',
    'cash_shortage_warning_label': 'المبلغ المستلم أقل من الإجمالي بـ @amount',
    'hold_cart_button': 'تعليق السلة',
    'held_carts_button': 'المعلقة',
    'held_carts_sheet_title': 'الفواتير المعلقة',
    'no_held_carts': 'لا توجد فواتير معلقة حالياً.',
    'restore_cart_button': 'استرجاع',
    'cart_held_success': 'تم تعليق الفاتورة بنجاح.',
    'held_cart_restored_success': 'تم استرجاع الفاتورة المعلقة.',
    'held_cart_stock_adjusted':
        'تم استرجاع الفاتورة مع تعديل بعض الكميات حسب المخزون المتاح حالياً.',
    'held_cart_items_summary': '@count أصناف',
    'continuous_scan_label': 'مسح متواصل',
    'continuous_scan_ready_hint':
        'امسح المنتجات تباعاً وستُضاف للسلة تلقائياً',
    'continuous_scan_added_prefix': 'تمت الإضافة: @name',
    'continuous_scan_cart_badge': 'السلة: @count',
    'done_button': 'تم',
    'invoices_debts_short_tab': 'ديون',
    'invoices_credit_short_tab': 'آجل',
    'val_saudi_phone_invalid':
        'أدخل رقماً سعودياً صحيحاً من 9 أرقام يبدأ بـ 5 (مثل 50 أو 55)',
    'val_uae_phone_invalid':
        'أدخل رقماً إماراتياً صحيحاً من 9 أرقام يبدأ بـ 50 أو 52 أو 54 أو 55 أو 56 أو 58',
    'val_qatar_phone_invalid':
        'أدخل رقماً قطرياً صحيحاً من 8 أرقام يبدأ بـ 3 أو 5 أو 6 أو 7',
    'val_kuwait_phone_invalid':
        'أدخل رقماً كويتياً صحيحاً من 8 أرقام يبدأ بـ 4 أو 5 أو 6 أو 9',
    'val_bahrain_phone_invalid':
        'أدخل رقماً بحرينياً صحيحاً من 8 أرقام يبدأ بـ 3 أو 66',
    'val_oman_phone_invalid':
        'أدخل رقماً عمانياً صحيحاً من 8 أرقام يبدأ بـ 7 أو 9',
    'val_egypt_phone_invalid':
        'أدخل رقماً مصرياً صحيحاً من 10 أرقام يبدأ بـ 10 أو 11 أو 12 أو 15',
    'val_jordan_phone_invalid':
        'أدخل رقماً أردنياً صحيحاً من 9 أرقام يبدأ بـ 77 أو 78 أو 79',
    'val_iraq_phone_invalid':
        'أدخل رقماً عراقياً صحيحاً من 10 أرقام يبدأ بـ 75 أو 77 أو 78 أو 79',
    'val_us_phone_invalid':
        'أدخل رقماً صحيحاً من 10 أرقام يبدأ برقم بين 2 و9',
  };

  static const Map<String, String> _en = {
    // App & General
    'app_name': 'Cashierak',
    'app_tagline': 'Smart sales and inventory management',
    'ok': 'OK',
    'cancel': 'Cancel',
    'save': 'Save',
    'save_changes': 'Save Changes',
    'retry': 'Try Again',
    'success_title': 'Success',
    'warning_title': 'Notice',
    'saved_locally_title': 'Saved on Device',
    'copy': 'Copy',
    'fill_now': 'Auto Fill',
    'copied_code': 'Verification code copied.',
    'language_label': 'Language',
    'arabic': 'العربية',
    'english': 'English',
    'switch_to_en': 'EN',
    'switch_to_ar': 'عربي',
    'dark_mode': 'Dark Mode',
    'light_mode': 'Light Mode',
    'appearance': 'Appearance',
    'coming_soon_phase2': 'This section will be activated in the next stage.',
    'coming_soon_phase3': 'Full point of sale will be activated soon.',

    // Connection Banner
    'offline_banner':
        'No internet connection — changes are saved on this device and will sync automatically when back online',
    'reconnected_banner': 'Internet connection restored',

    // Roles & Store
    'role_owner': 'Store Owner',
    'role_cashier': 'Cashier',
    'store_label': 'Store',
    'currency_label': 'Currency',
    'account_section': 'Account Details',
    'preferences_section': 'Preferences',

    // Navigation Tabs
    'tab_home': 'Home',
    'tab_pos': 'POS',
    'tab_inventory': 'Inventory',
    'tab_products': 'Products',
    'tab_more': 'More',
    'tab_invoices_settings': 'Invoices & Settings',

    // Shell Placeholders
    'home_welcome_title': 'Dashboard',
    'home_welcome_subtitle':
        'Welcome to Cashierak! Daily sales, profit insights, and top-selling items will appear here.',
    'pos_placeholder_title': 'Quick Point of Sale',
    'pos_placeholder_subtitle':
        'Scan products by barcode and issue receipts seamlessly even without internet.',
    'invoices_section_title': 'Recent Invoices',
    'invoices_placeholder_subtitle':
        'Your issued invoices and their sync status will appear here once POS is activated.',

    // Auth — Login
    'login_welcome': 'Welcome Back',
    'login_subtitle': 'Sign in to manage your store with ease',
    'email_label': 'Email Address',
    'email_hint': 'Enter your email address',
    'password_label': 'Password',
    'password_hint': 'Enter your password',
    'show_password': 'Show password',
    'hide_password': 'Hide password',
    'forgot_password_link': 'Forgot password?',
    'login_button': 'Sign In',
    'no_account_question': 'Don\'t have an account?',
    'create_store_account_link': 'Create a new store account',
    'verify_email_required':
        'Please verify your email address first using the verification code.',

    // Auth — Register
    'register_appbar': 'New Store Account',
    'register_title': 'Create a New Store Account',
    'register_subtitle':
        'Enter your details and store information to get started with Cashierak',
    'full_name_label': 'Full Name',
    'full_name_hint': 'Enter your full name',
    'store_name_label': 'Store Name',
    'store_name_hint': 'e.g., Al-Barakah Store',
    'confirm_password_label': 'Confirm Password',
    'confirm_password_hint': 'Re-enter your password',
    'create_account_button': 'Create Account',
    'have_account_question': 'Already have an account?',
    'register_success_otp':
        'Account created! Enter the verification code sent to your email.',

    // Auth — Verify OTP
    'verify_otp_title': 'Verify Your Account',
    'verify_otp_subtitle': 'Enter the 6-digit verification code sent to',
    'verify_button': 'Verify Code',
    'resend_code_button': 'Resend Code',
    'resend_in_seconds': 'Resend in @seconds s',
    'otp_resent_success':
        'A new verification code has been sent to your email.',
    'otp_verified_success':
        'Your account has been verified! You can sign in now.',
    'trial_code_hint': 'Trial verification code:',
    'otp_incomplete_error': 'Please enter the complete 6-digit code.',

    // Auth — Forgot & Reset Password
    'forgot_password_title': 'Reset Password',
    'forgot_password_subtitle':
        'Enter your registered email and we will send a verification code to reset your password.',
    'send_code_button': 'Send Verification Code',
    'forgot_code_sent': 'A verification code has been sent to your email.',
    'reset_password_title': 'Set a New Password',
    'reset_password_subtitle':
        'Enter the 6-digit verification code and choose a new password.',
    'new_password_label': 'New Password',
    'new_password_hint': 'Enter your new password',
    'reset_password_button': 'Save New Password',
    'reset_password_success':
        'Password updated successfully! You can sign in now.',

    // Validation Messages
    'val_full_name_required': 'Please enter your full name.',
    'val_full_name_short': 'Full name must be at least 2 characters.',
    'val_store_name_required': 'Please enter your store name.',
    'val_store_name_short': 'Store name must be at least 2 characters.',
    'val_email_required': 'Please enter your email address.',
    'val_email_invalid': 'Please enter a valid email address.',
    'val_password_required': 'Please enter your password.',
    'val_password_short': 'Password must be at least 6 characters.',
    'val_confirm_password_required': 'Please confirm your password.',
    'val_passwords_mismatch': 'Passwords do not match.',
    'val_product_name_required': 'Please enter the product name.',
    'val_product_name_short': 'Product name must be at least 2 characters.',
    'val_price_required': 'Please enter the price.',
    'val_price_invalid': 'Please enter a valid price greater than zero.',

    // Products & Sync
    'products_title': 'Products',
    'inventory_title': 'Inventory',
    'logout': 'Sign Out',
    'logout_confirm_message': 'Are you sure you want to sign out?',
    'add_product': 'Add Product',
    'add_product_title': 'Add New Product',
    'edit_product_title': 'Edit Product',
    'product_name_label': 'Product Name',
    'product_name_hint': 'Enter product name',
    'price_label': 'Price',
    'price_hint': '0',
    'price_prefix': 'Price:',
    'edit': 'Edit',
    'delete': 'Delete',
    'loading_products': 'Loading products...',
    'no_products_title': 'No products yet',
    'no_products_subtitle': 'Tap the add button to create your first product',
    'no_products_cashier_subtitle': 'No products have been added yet',
    'stat_total': 'Total',
    'stat_synced': 'Synced',
    'stat_pending': 'Pending',
    'sync_button': 'Sync',
    'syncing_label': 'Syncing',
    'badge_synced': 'Synced',
    'badge_pending_create': 'Waiting to Upload',
    'badge_pending_update': 'Waiting to Update',
    'badge_pending_delete': 'Waiting to Delete',
    'delete_product_title': 'Delete Product',
    'delete_product_choose': 'Choose how to remove "@name":',
    'delete_local_title': 'Remove from this device only',
    'delete_local_subtitle':
        'Removes the product from your device without deleting it from the store.',
    'delete_permanent_title': 'Delete permanently',
    'delete_permanent_subtitle':
        'Permanently deletes the product from your device and the store.',
    'sync_offline_notice':
        'No internet connection right now. Changes will sync automatically when back online.',
    'sync_success': 'Products synced successfully',
    'sync_failed': 'Could not sync products. Please try again.',
    'product_added_success': 'Product added successfully',
    'product_added_local':
        'Product saved on your device and will sync automatically when online',
    'product_add_failed': 'Could not add product. Please try again.',
    'product_updated_success': 'Product updated successfully',
    'product_updated_local':
        'Changes saved on your device and will sync automatically when online',
    'product_update_failed': 'Could not update product. Please try again.',
    'product_removed_local': 'Product removed from this device',
    'product_remove_local_failed':
        'Could not remove product from this device. Please try again.',
    'product_deleted_permanent': 'Product permanently deleted',
    'product_deleted_pending':
        'Product removed and will be deleted permanently when back online',
    'product_delete_failed': 'Could not delete product. Please try again.',

    // API Error Messages
    'err_network':
        'Unable to reach the service. Please check your internet connection and try again.',
    'err_timeout': 'The connection took too long. Please try again.',
    'err_server': 'The service is temporarily unavailable. Please try later.',
    'err_invalid_credentials': 'Incorrect email address or password.',
    'err_session_expired': 'Your session has ended. Please sign in again.',
    'err_invalid_input':
        'Some entered details are invalid. Please review them and try again.',
    'err_unexpected': 'Something went wrong. Please try again.',
    'err_cancelled': 'Request cancelled.',
    'err_certificate':
        'Could not verify connection security. Please try again later.',
    'err_forbidden': 'You do not have permission to perform this action.',
    'err_not_found': 'The requested item was not found or was already removed.',
    'err_duplicate_email': 'This email address is already registered.',
    'err_invalid_email': 'Please enter a valid email address.',
    'err_password_short':
        'Password is too short. Please choose a longer password.',
    'err_password_special':
        'Password must include at least one special symbol.',
    'err_password_digit': 'Password must include at least one number.',
    'err_password_lower':
        'Password must include at least one lowercase letter.',
    'err_password_upper':
        'Password must include at least one uppercase letter.',
    'err_password_unique': 'Password must contain more distinct characters.',
    'err_invalid_code': 'The verification code is incorrect or has expired.',
    'err_locked_out':
        'This account is temporarily locked due to repeated attempts. Please try later.',
    'err_required_fields': 'Please fill in all required fields.',
    'err_login_failed': 'Could not complete sign in. Please try again.',
    'err_register_failed': 'Could not create the account. Please try again.',
    'err_product_read_failed': 'Could not read product details.',

    // Phase 2 — Inventory Upgraded, Categories & Barcode
    'search_products_hint': 'Search name or barcode',
    'scan_barcode': 'Scan Barcode',
    'barcode_label': 'Barcode',
    'barcode_hint': 'Barcode (optional)',
    'barcode_scanner_title': 'Scan Barcode',
    'barcode_scanner_hint': 'Point your camera at the product barcode',
    'toggle_flash': 'Flash',
    'switch_camera': 'Switch Camera',
    'all_categories': 'All',
    'low_stock_only': 'Low Stock Only',
    'low_stock_badge': 'Low Stock',
    'no_category': 'Uncategorized',
    'category_label': 'Category',
    'sale_price_label': 'Sale Price',
    'cost_price_label': 'Cost Price',
    'cost_price_hint': '0',
    'stock_quantity_label': 'Quantity',
    'stock_quantity_hint': '0',
    'min_stock_alert_label': 'Min Alert',
    'min_stock_alert_hint': '5',
    'quantity_prefix': 'In stock:',
    'cost_prefix': 'Cost:',
    'val_cost_price_invalid': 'Please enter a valid cost price (zero or more).',
    'val_quantity_invalid': 'Please enter a valid quantity (zero or more).',
    'val_min_stock_invalid': 'Please enter a valid alert level (zero or more).',
    'no_search_results': 'No matching products found',
    'no_search_results_subtitle':
        'Try adjusting your search or choosing another category',

    // Categories
    'categories_title': 'Categories',
    'manage_categories': 'Manage Categories',
    'add_category': 'Add Category',
    'add_category_title': 'Add New Category',
    'edit_category_title': 'Edit Category',
    'category_name_label': 'Category Name',
    'category_name_hint': 'e.g., Beverages, Electronics',
    'val_category_name_required': 'Please enter a category name.',
    'val_category_name_short': 'Category name must be at least 2 characters.',
    'no_categories_title': 'No categories yet',
    'no_categories_subtitle':
        'Add categories to organize your store inventory easily',
    'category_added_success': 'Category added successfully',
    'category_added_local':
        'Category saved on your device and will sync when online',
    'category_updated_success': 'Category updated successfully',
    'category_updated_local':
        'Category changes saved on your device and will sync when online',
    'category_deleted_success': 'Category deleted successfully',
    'category_deleted_pending':
        'Category removed and will be deleted when online',
    'delete_category_title': 'Delete Category',
    'delete_category_confirm':
        'Are you sure you want to delete category "@name"?',

    // Dashboard & Accounting
    'dashboard_title': 'Dashboard',
    'today_sales': 'Today\'s Sales',
    'today_net_profit': 'Real Net Profit',
    'today_invoices_count': '@count invoices today',
    'unpaid_debts': 'Unpaid Debts',
    'unpaid_debts_count': '@count credit invoices',
    'today_expenses': 'Today\'s Expenses',
    'month_purchases': 'Month Purchases',
    'low_stock_items': 'Low Stock',
    'low_stock_tap_hint': 'Tap to view',
    'last_7_days_sales': 'Last 7 Days Sales',
    'top_selling_products': 'Top Selling Products',
    'sold_units': '@count units sold',
    'no_sales_chart_data': 'No sales data for the last 7 days yet',
    'no_top_products_yet': 'No sales recorded yet to show top sellers',
    'showing_cached_summary': 'Showing the latest summary saved on this device',
    'low_stock_sheet_title': 'Low Stock Products',
    'no_low_stock_items': 'Great! All products are sufficiently stocked.',
    'min_alert_prefix': 'Alert level:',
    'after_expenses_hint': 'After expenses',

    // Notifications
    'notifications_title': 'Notifications',
    'mark_all_read': 'Mark All Read',
    'clear_notifications': 'Clear All',
    'clear_notifications_confirm':
        'Are you sure you want to clear all notifications?',
    'no_notifications_title': 'No notifications yet',
    'no_notifications_subtitle':
        'Low-stock alerts and sync completion updates will appear here',
    'notif_low_stock_title': 'Low Stock Alert',
    'notif_low_stock_body':
        'Product "@name" is running low (@qty remaining).',
    'notif_sync_complete_title': 'Sync Completed',
    'notif_sync_complete_body':
        'Successfully synced @count pending changes with your store.',

    // Phase 3 — POS, Invoices, Debts & PDF
    'pos_search_hint': 'Search name or barcode',
    'clear_cart': 'Clear Cart',
    'cart_title': 'Sales Cart',
    'cart_items_count': '@count items in cart',
    'review_and_checkout': 'Review & Checkout',
    'discount_optional_label': 'Discount (Optional)',
    'discount_label': 'Discount',
    'subtotal_label': 'Subtotal',
    'final_total_label': 'Final Total',
    'payment_method_label': 'Payment Method',
    'payment_cash': 'Cash',
    'payment_credit': 'Credit (Debt)',
    'payment_status_label': 'Payment Status',
    'status_paid': 'Paid',
    'status_unpaid_debt': 'Unpaid Debt',
    'customer_name_label': 'Customer Name',
    'customer_name_hint': 'Enter customer name for credit sale',
    'val_customer_name_required':
        'Please enter the customer name for credit sales.',
    'issue_invoice_button': 'Issue Invoice',
    'invoice_issue_failed': 'Could not issue invoice. Please try again.',
    'barcode_product_not_found': 'No product matched this barcode.',
    'receipt_title': 'Invoice Receipt',
    'invoice_issued_success': 'Invoice Issued Successfully',
    'invoice_saved_offline_notice':
        'Invoice saved on this device and will upload automatically when back online.',
    'invoice_label': 'Invoice',
    'date_label': 'Date',
    'cashier_label': 'Cashier',
    'qty_short': 'Qty',
    'line_total_label': 'Total',
    'receipt_thank_you': 'Thank you for shopping with us!',
    'share_invoice_pdf': 'Share Invoice (PDF)',
    'pdf_share_failed': 'Could not generate invoice PDF. Please try again.',
    'new_sale_button': 'New Sale',
    'invoices_and_debts_title': 'Invoices & Debts',
    'unpaid_debts_tab': 'Unpaid Debts',
    'date_all': 'All',
    'date_today': 'Today',
    'date_last7': 'Last 7 Days',
    'no_invoices_found': 'No matching invoices found',
    'no_invoices_subtitle':
        'Invoices will appear here automatically after completing your first sale from POS.',
    'exit_app_title': 'Exit App',
    'exit_app_message': 'Do you want to exit Cashierak?',
    'exit_app_button': 'Exit',
    'out_of_stock_badge': 'Out of stock',
    'out_of_stock_error': 'This product is currently out of stock',
    'max_stock_reached_error': 'Cannot exceed available stock (@qty)',
    'custom_date_range': 'Custom Range',
    'select_date_range_help': 'Select Date Range',
    'invoice_profit_label': 'Profit',
    'mark_paid_button': 'Mark Paid',
    'mark_paid_title': 'Confirm Debt Payment',
    'mark_paid_confirm':
        'Confirm receiving @amount for invoice @number and mark it as paid?',
    'invoice_marked_paid_success': 'Invoice marked as paid successfully.',
    'invoices_synced_success': 'Invoices synced successfully.',

    // Phase 3 — Purchases & Expenses
    'purchases_title': 'Purchases & Restocking',
    'add_purchase': 'New Purchase',
    'add_purchase_title': 'Add Purchase Invoice',
    'supplier_name_label': 'Supplier Name',
    'supplier_name_hint': 'Enter supplier or vendor name',
    'val_supplier_required': 'Please enter the supplier name.',
    'notes_optional_label': 'Notes (Optional)',
    'purchase_add_item_section': 'Purchased Items',
    'select_product_label': 'Select product from inventory',
    'custom_item_option': 'Custom / New item',
    'purchase_items_required': 'Please add at least one item to the purchase.',
    'purchase_added_success':
        'Purchase saved and inventory updated successfully.',
    'purchase_deleted_success': 'Purchase deleted successfully.',
    'delete_purchase_title': 'Delete Purchase',
    'delete_purchase_confirm':
        'Are you sure you want to delete this purchase invoice?',
    'no_purchases_title': 'No purchase invoices yet',
    'no_purchases_subtitle':
        'Record supplier restocking invoices to update inventory automatically',
    'expenses_title': 'Daily Expenses',
    'add_expense': 'Add Expense',
    'add_expense_title': 'Record New Expense',
    'expense_title_label': 'Expense Title',
    'expense_title_hint': 'e.g., Rent, Electricity, Delivery',
    'val_expense_title_required': 'Please enter the expense title.',
    'amount_label': 'Amount',
    'val_amount_invalid': 'Please enter a valid amount greater than zero.',
    'expense_category_optional': 'Category (Optional)',
    'expense_added_success': 'Expense recorded successfully.',
    'expense_deleted_success': 'Expense deleted successfully.',
    'delete_expense_title': 'Delete Expense',
    'delete_expense_confirm': 'Are you sure you want to delete "@title"?',
    'no_expenses_title': 'No expenses recorded yet',
    'no_expenses_subtitle':
        'Track your daily expenses to monitor real net profit',

    // Phase 3 — Staff & 5 Flexible Permissions
    'staff_title': 'Staff Management',
    'add_staff': 'Add Cashier',
    'add_staff_title': 'Add New Cashier',
    'no_staff_title': 'No staff members yet',
    'no_staff_subtitle':
        'Add cashiers to your store and customize each cashier\'s permissions',
    'staff_active': 'Active',
    'staff_inactive': 'Disabled',
    'activate_staff': 'Enable Account',
    'deactivate_staff': 'Disable Account',
    'edit_permissions_button': 'Edit Permissions',
    'edit_permissions_title': '@name\'s Permissions',
    'staff_permissions_section': 'Cashier Permissions',
    'perm_give_discount': 'Allow giving discounts on invoices',
    'perm_sell_on_credit': 'Allow credit sales & marking debts paid',
    'perm_manage_products': 'Allow adding & editing products',
    'perm_view_cost_profit': 'Allow viewing cost prices & profit',
    'perm_view_all_invoices': 'Allow viewing all store invoices',
    'staff_added_success': 'Cashier added successfully.',
    'staff_status_updated': 'Cashier account status updated.',
    'staff_permissions_updated': 'Cashier permissions updated successfully.',

    // Phase 3 — Settings, Store Edit, Password & Account Deletion
    'management_section': 'Store Management',
    'manual_sync_title': 'Sync All Data Now',
    'manual_sync_subtitle': 'Refresh products, categories, and invoices',
    'edit_store_settings': 'Edit Store Name & Currency',
    'store_updated_success': 'Store details updated successfully.',
    'change_password_title': 'Change Password',
    'current_password_label': 'Current Password',
    'password_changed_success': 'Password changed successfully.',
    'delete_account_button': 'Delete Account & Store Permanently',
    'delete_account_title': 'Delete Account & Store Permanently',
    'delete_account_warning':
        'Warning: This permanently deletes your account, store, products, and invoices and cannot be undone. Enter your password to confirm.',
    'confirm_with_password_label': 'Enter your password to confirm',
    'confirm_delete_account': 'Confirm Permanent Deletion',
    'account_deleted_success': 'Account and store deleted permanently.',

    // v2.0 — Financial Reports
    'financial_reports_title': 'Financial Reports',
    'reports_shortcut_label': 'Reports',
    'report_this_month': 'This Month',
    'report_period_label': 'Period',
    'report_generated_at': 'Generated At',
    'report_summary_section': 'Financial Summary',
    'report_total_sales': 'Total Sales',
    'report_cash_sales': 'Cash Sales',
    'report_credit_sales': 'Credit Sales',
    'report_invoices_count_short': '@count invoices',
    'report_sales_profit': 'Sales Profit',
    'report_operating_expenses': 'Operating Expenses',
    'report_real_net_profit': 'Real Net Profit',
    'report_net_profit_formula': 'Sales profit (@profit) - Expenses (@expenses)',
    'report_period_purchases': 'Period Purchases',
    'report_unpaid_debts': 'Unpaid Debts',
    'report_records_count': '@count entries',
    'report_top_products_section': 'Top Selling Products',
    'report_no_top_products': 'No product sales recorded in this period.',
    'report_revenue_col': 'Sales',
    'report_expenses_summary_section': 'Expenses Summary',
    'report_no_expenses': 'No expenses recorded in this period.',
    'report_expense_item_col': 'Item / Category',
    'report_count_col': 'Count',
    'report_general_expense': 'General Expense',
    'report_empty_title': 'No financial data for this period',
    'report_empty_subtitle':
        'Try choosing another date range or record sales and expenses first.',
    'report_offline_notice':
        'You are currently offline; showing invoices saved on this device only. Connect to the internet for the complete financial report.',
    'report_offline_empty':
        'Please connect to the internet to load the full financial report.',
    'export_share_report_pdf': 'Export & Share Report (PDF)',
    'report_pdf_export_failed':
        'Could not generate the financial report PDF. Please try again.',

    // v2.0 Batch 2 — Live Permissions, Customers, Partial Payments, WhatsApp & Returns
    'account_disabled_error':
        'Your account has been disabled by the store owner.',
    'customers_and_debts_title': 'Customers & Debts',
    'add_customer': 'Add Customer',
    'add_customer_title': 'Add New Customer',
    'edit_customer_title': 'Edit Customer Details',
    'search_customers_hint': 'Search by customer name or phone...',
    'only_with_debt_filter': 'With Debt Only',
    'customer_total_credit_label': 'Total Credit',
    'customer_total_paid_label': 'Paid',
    'customer_remaining_label': 'Remaining',
    'customer_no_debt_badge': 'Settled',
    'customer_phone_label': 'Phone Number (Optional)',
    'customer_phone_hint': 'e.g., 967771234567',
    'val_customer_name_short':
        'Please enter the customer name (at least 2 characters).',
    'no_customers_title': 'No customers yet',
    'no_customers_subtitle':
        'Add customers to track credit balances, partial payments, and send reminders easily',
    'customers_offline_notice':
        'Please connect to the internet to manage the customer ledger and payments.',
    'customer_added_success': 'Customer added successfully.',
    'customer_updated_success': 'Customer details updated successfully.',
    'customer_deleted_success': 'Customer deleted successfully.',
    'delete_customer_title': 'Delete Customer',
    'delete_customer_confirm': 'Are you sure you want to delete "@name"?',
    'customer_statement_title': 'Customer Statement',
    'customer_credit_invoices_section': 'Credit Invoices',
    'customer_no_credit_invoices': 'No credit invoices for this customer yet.',
    'customer_payments_history_section': 'Payment History',
    'customer_no_payments': 'No payments recorded yet.',
    'record_payment_button': 'Record Payment',
    'record_payment_title': 'Record New Payment',
    'payment_amount_label': 'Payment Amount',
    'payment_invoice_optional_label': 'Apply to specific invoice (Optional)',
    'payment_general_account_option': 'General account payment',
    'pay_full_amount_chip': 'Full Amount',
    'val_payment_exceeds_debt':
        'Payment amount cannot exceed the remaining balance.',
    'payment_recorded_success':
        'Payment recorded and account updated successfully.',
    'whatsapp_reminder_button': 'WhatsApp Reminder',
    'whatsapp_add_phone_first':
        'No phone number saved for this customer. Please edit the customer and add a phone number first.',
    'whatsapp_open_failed': 'Could not open WhatsApp on this device.',
    'whatsapp_reminder_message':
        'Hello @customer, warm greetings from @store. This is a friendly reminder that your remaining balance is @amount. Thank you for your business!',
    'pick_customer_button': 'Choose Customer from Ledger',
    'linked_customer_hint': 'Linked to customer: @name',
    'return_status_partial': 'Partial Return',
    'return_status_full': 'Full Return',
    'invoice_paid_remaining_label': 'Paid: @paid / Remaining: @remaining',
    'return_items_button': 'Return Items',
    'return_items_title': 'Return Invoice Items',
    'returnable_max_hint': 'Returnable: @max',
    'returned_qty_hint': 'Returned @count',
    'returned_amount_label': 'Returned Amount',
    'return_reason_optional_label': 'Return Reason (Optional)',
    'return_reason_hint': 'e.g., Exchange or damaged item',
    'return_estimated_refund_label': 'Estimated Refund Total',
    'confirm_return_button': 'Confirm Return',
    'return_select_items_error':
        'Please select a quantity for at least one item to return.',
    'invoice_return_success':
        'Items returned and inventory & invoice updated successfully.',

    // v3.0 Batch 3A — Shifts, Expiry Dates, Multi-Unit & Offline Purchases/Expenses
    'shifts_title': 'Shifts & Cash Drawer',
    'shift_label': 'Shift',
    'shift_no_open_title': 'No Open Shift Right Now',
    'shift_no_open_subtitle':
        'Open a new shift to record your opening drawer balance and reconcile cash accurately when closing.',
    'open_new_shift_button': 'Open New Shift',
    'shift_open_badge': 'Open Shift',
    'shift_opening_balance': 'Opening Balance',
    'shift_debt_collections': 'Debt Collections',
    'shift_cash_refunds': 'Cash Refunds',
    'shift_expected_cash': 'Expected Cash in Drawer',
    'shift_actual_cash': 'Actual Cash in Drawer',
    'shift_difference_label': 'Difference',
    'close_shift_z_report_button': 'Close Drawer (Z-Report)',
    'confirm_close_shift_button': 'Confirm Close Shift',
    'shift_z_report_result_title': 'Drawer Reconciliation Result',
    'shift_status_balanced': 'Balanced',
    'shift_status_surplus': 'Cash Surplus',
    'shift_status_shortage': 'Cash Shortage',
    'shift_history_section': 'Previous Shifts',
    'shift_no_history': 'No closed shifts found for this period yet.',
    'shifts_offline_notice':
        'Please connect to the internet to manage shifts and cash drawer.',
    'shift_opened_success': 'Shift opened successfully.',
    'shift_closed_success': 'Shift closed and report saved successfully.',
    'val_opening_balance_invalid':
        'Please enter a valid opening balance (zero or more).',
    'val_actual_cash_invalid':
        'Please enter a valid actual cash amount (zero or more).',

    'expiry_date_optional_label': 'Expiry Date (Optional)',
    'expiry_date_pick_hint': 'Tap to select expiry date',
    'expiring_soon_filter': 'Expiring Soon',
    'expiring_soon_title': 'Expiring Soon',
    'expiring_soon_sheet_title': 'Expired & Expiring Soon Products',
    'no_expiring_soon_items':
        'Great! No expired or soon-to-expire products found.',
    'product_expired_badge': 'Expired',
    'product_expiring_days_badge': 'Expires in @days d',
    'units_section_title': 'Units (e.g., Piece / Carton)',
    'base_unit_name_label': 'Base Unit',
    'base_unit_name_hint': 'Piece',
    'secondary_unit_name_label': 'Bulk Unit',
    'secondary_unit_name_hint': 'Carton',
    'secondary_unit_factor_label': 'Units / Pack',
    'secondary_unit_price_label': 'Bulk Price',
    'val_secondary_factor_invalid': 'Factor must be greater than 1.',
    'unit_base_default': 'Piece',

    'purchase_saved_offline':
        'Purchase saved and local inventory updated; it will upload automatically when online.',
    'expense_saved_offline':
        'Expense saved on this device and will upload automatically when online.',

    // v3.0 Batch 3B — Thermal Printer, Excel Export & Tablet POS Split View
    'thermal_printer_title': 'Thermal Printer',
    'thermal_print_button': 'Thermal Print',
    'printer_paper_width_title': 'Receipt Paper Width',
    'printer_paper_58mm': '58 mm (Compact)',
    'printer_paper_80mm': '80 mm (Wide)',
    'printer_default_section': 'Default Printer',
    'printer_remove_default': 'Remove',
    'printer_none_selected':
        'No default printer selected yet. Tap Refresh to choose your paired Bluetooth printer.',
    'printer_paired_section': 'Paired Bluetooth Printers',
    'printer_refresh_devices': 'Refresh',
    'printer_scan_hint':
        'Make sure your thermal printer is paired in device Bluetooth settings, then tap Refresh.',
    'printer_choose_button': 'Select',
    'printer_selected_badge': 'Selected',
    'printer_test_receipt_button': 'Print Test Receipt',
    'printer_test_sample_item': 'Sample Test Item',
    'printer_saved_success': 'Saved "@name" as your default printer.',
    'printer_print_success': 'Receipt sent to the thermal printer successfully.',
    'printer_select_first_notice':
        'Please select a default thermal printer first.',
    'printer_permission_denied':
        'Please allow Bluetooth permission to connect to your thermal printer.',
    'printer_bluetooth_off':
        'Bluetooth is currently off. Please turn on Bluetooth and try again.',
    'printer_no_paired_devices':
        'No paired printers found. Pair your printer in device settings first.',
    'printer_connection_failed':
        'Could not connect to the printer. Make sure it is powered on and nearby.',
    'printer_print_failed': 'Could not complete printing. Please try again.',

    'export_report_pdf': 'Export PDF',
    'export_report_excel': 'Export Excel',
    'report_excel_metric_col': 'Financial Metric',
    'report_excel_value_col': 'Value',
    'report_excel_invoices_count': 'Invoices Count',
    'report_excel_export_failed':
        'Could not generate the Excel report. Please try again.',

    'pos_cart_empty_hint':
        'Tap any product from the list to add it to the sales cart immediately.',
    'purchase_new_product_btn': 'New Product',
    'purchase_add_item_btn': 'Add',
    'quick_add_product_title': 'Quick Add Product',
    'quick_add_product_subtitle':
        'Saves the product to inventory with 0 stock and selects it automatically in this purchase.',

    // Mobile Phone + Country Code & SMS / Email Fallback OTP
    'select_country_code_title': 'Select Country Code',
    'mobile_number_label': 'Mobile Number',
    'mobile_number_hint': 'Enter mobile number',
    'val_phone_required': 'Please enter your mobile number.',
    'val_yemen_phone_invalid':
        'Enter a valid 9-digit Yemeni number starting with 77, 78, 71, 73, or 70',
    'val_intl_phone_invalid':
        'Enter a valid mobile number between 8 and 12 digits.',
    'register_success_otp_sms':
        'Account created! Enter the verification code sent via SMS to your mobile.',
    'verify_otp_subtitle_sms':
        'Enter the 6-digit verification code sent via SMS to',
    'otp_fallback_to_email_button': 'Didn\'t receive SMS? Send via Email',
    'otp_resent_sms_success':
        'A new verification code has been sent via SMS to your phone.',
    'otp_resent_email_fallback_success':
        'Verification code sent to your email address successfully.',
    'err_too_many_requests':
        'Too many attempts right now. Please wait a moment and try again.',
    'err_too_many_requests_wait':
        'Please wait @seconds seconds before trying again.',

    // Splash & Onboarding
    'onboarding_skip': 'Skip',
    'onboarding_next': 'Next',
    'onboarding_get_started': 'Get Started',
    'onboarding_slide1_title': 'Sell Faster.. Even Offline',
    'onboarding_slide1_subtitle':
        'Scan barcodes, issue invoices, and manage stock and expiry dates effortlessly with automatic sync once you are back online.',
    'onboarding_slide2_title': 'Debt Ledger & Printing in Your Pocket',
    'onboarding_slide2_subtitle':
        'Track credit sales and partial payments, remind customers via WhatsApp in one tap, and print receipts on Bluetooth thermal printers.',
    'onboarding_slide3_title': 'Your Profits & Shifts Under Control',
    'onboarding_slide3_subtitle':
        'Monitor real profits and expenses, export PDF & Excel reports, and manage cash drawer shifts and cashier permissions securely.',

    // Legal (Privacy Policy & Terms of Use) & Support
    'legal_title': 'Privacy & Terms of Use',
    'privacy_policy_tab': 'Privacy Policy',
    'terms_of_use_tab': 'Terms of Use',
    'agree_terms_prefix': 'I agree to the ',
    'agree_terms_and': ' and ',
    'privacy_policy_link': 'Privacy Policy',
    'terms_of_use_link': 'Terms of Use',
    'about_support_section': 'About & Support',
    'legal_menu_title': 'Privacy Policy & Terms of Use',
    'contact_support_title': 'Contact Support',
    'support_email_subject': 'Support - Cashierak App',
    'support_email_copied': 'Support email copied: @email',
    'contact_support_button': 'Email Support Team',

    'privacy_s1_title': 'Data We Collect to Run Your Store',
    'privacy_s1_body':
        'Cashierak stores the information you enter to operate your business: account and store details, products, categories and expiry dates, sales invoices and returns, purchases and expenses, customer ledger, debts and payment records, cash shifts, and staff permissions.',
    'privacy_s2_title': 'Permissions & Their Purpose',
    'privacy_s2_body':
        '• Camera: Used solely for scanning product barcodes without saving any photos or videos.\n• Bluetooth: Used solely to connect to 58mm/80mm thermal printers for printing receipts.\n• Notifications: Used to alert you about low stock, upcoming expiry dates, and completed syncs.\n• Sharing: Used to export PDF/Excel reports or open WhatsApp at your direct request without accessing your phone contacts.',
    'privacy_s3_title': 'Offline Storage & Cloud Sync',
    'privacy_s3_body':
        'The app keeps a secure local copy of your store records on your device so you can keep selling even without internet, then syncs pending changes automatically with your store account once connected.',
    'privacy_s4_title': 'Verification Codes & Advertising Privacy',
    'privacy_s4_body':
        'Verification messages (via SMS or email) are used strictly to protect your account and confirm your identity. We never sell or share your store or customer data with any advertising or third-party marketing networks.',
    'privacy_s5_title': 'Permanent Account & Data Deletion',
    'privacy_s5_body':
        'Store owners can permanently delete their account, store, and all associated data anytime inside the app via: Settings -> Delete Account & Store Permanently. Only language and appearance preferences remain on the device.',
    'privacy_s6_title': 'Contact Us',
    'privacy_s6_body':
        'For any privacy questions or technical assistance, please reach out to our official support email:',

    'terms_s1_title': 'Nature of the Service',
    'terms_s1_body':
        'Cashierak is provided as a practical digital tool to help stores manage point of sale, inventory, and daily records. It does not constitute official accounting, legal, or tax advice.',
    'terms_s2_title': 'Store Owner & Staff Responsibility',
    'terms_s2_body':
        'The store owner is responsible for keeping account passwords confidential and properly managing cashier accounts and permissions, including discounts, credit sales, and inventory editing.',
    'terms_s3_title': 'Periodic Sync Responsibility',
    'terms_s3_body':
        'While Cashierak supports offline operation, you are responsible for connecting to the internet periodically so locally stored invoices, purchases, and expenses sync safely to your store account.',
    'terms_s4_title': 'Fair Use & Verification Protection',
    'terms_s4_body':
        'You agree to use the app for lawful commercial purposes only and not to misuse or repeatedly abuse the verification code (OTP) delivery service.',
    'terms_s5_title': 'Account Deletion & Updates to Terms',
    'terms_s5_body':
        'You may stop using the app or permanently delete your account at any time from Settings. We may update these terms in the future to improve the service, and the latest version will always be available here.',

    // UX Polish — Share Receipt, Quick Quantity, Quick Discount, Offline Customers
    'share_receipt_button': 'Share Receipt',
    'quick_qty_dialog_title': 'Edit Quantity',
    'quick_qty_input_label': 'Quantity',
    'quick_qty_max_hint': 'Maximum available: @max',
    'val_quick_qty_invalid': 'Enter a valid quantity greater than zero.',
    'quick_discount_5': '5% Off',
    'quick_discount_10': '10% Off',
    'clear_discount_chip': 'No Discount',
    'discount_exceeds_subtotal_error':
        'Discount cannot exceed the subtotal amount.',
    'customers_cached_offline_hint':
        'Showing saved customers ledger from this device (offline).',

    // POS Final Polish — Cash Change, Hold Cart, Continuous Scan
    'cash_received_optional_label': 'Amount Received from Customer (Optional)',
    'cash_exact_chip': 'Exact',
    'cash_change_due_label': 'Change due: @amount',
    'cash_shortage_warning_label': 'Received amount is short by @amount',
    'hold_cart_button': 'Hold Cart',
    'held_carts_button': 'Held',
    'held_carts_sheet_title': 'Held Carts',
    'no_held_carts': 'No held carts right now.',
    'restore_cart_button': 'Restore',
    'cart_held_success': 'Cart held successfully.',
    'held_cart_restored_success': 'Held cart restored.',
    'held_cart_stock_adjusted':
        'Cart restored with quantities adjusted to match current stock.',
    'held_cart_items_summary': '@count items',
    'continuous_scan_label': 'Continuous Scan',
    'continuous_scan_ready_hint':
        'Scan products one after another to add them automatically',
    'continuous_scan_added_prefix': 'Added: @name',
    'continuous_scan_cart_badge': 'Cart: @count',
    'done_button': 'Done',
    'invoices_debts_short_tab': 'Debts',
    'invoices_credit_short_tab': 'Credit',
    'val_saudi_phone_invalid':
        'Enter a valid 9-digit Saudi number starting with 5 (e.g., 50 or 55)',
    'val_uae_phone_invalid':
        'Enter a valid 9-digit UAE number starting with 50, 52, 54, 55, 56, or 58',
    'val_qatar_phone_invalid':
        'Enter a valid 8-digit Qatari number starting with 3, 5, 6, or 7',
    'val_kuwait_phone_invalid':
        'Enter a valid 8-digit Kuwaiti number starting with 4, 5, 6, or 9',
    'val_bahrain_phone_invalid':
        'Enter a valid 8-digit Bahraini number starting with 3 or 66',
    'val_oman_phone_invalid':
        'Enter a valid 8-digit Omani number starting with 7 or 9',
    'val_egypt_phone_invalid':
        'Enter a valid 10-digit Egyptian number starting with 10, 11, 12, or 15',
    'val_jordan_phone_invalid':
        'Enter a valid 9-digit Jordanian number starting with 77, 78, or 79',
    'val_iraq_phone_invalid':
        'Enter a valid 10-digit Iraqi number starting with 75, 77, 78, or 79',
    'val_us_phone_invalid':
        'Enter a valid 10-digit number starting with 2 to 9',
  };
}
