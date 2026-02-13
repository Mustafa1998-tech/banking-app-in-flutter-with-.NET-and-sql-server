import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const BankingApp());

class AppColors {
  static const primary = Color(0xFF0A7F5A);
  static const primaryDark = Color(0xFF075A40);
  static const accent = Color(0xFFB79B5B);
  static const background = Color(0xFFF4F6F8);
  static const card = Colors.white;
  static const textDark = Color(0xFF1C1C1E);
  static const textMuted = Color(0xFF8A8F94);
  static const success = Color(0xFF2E7D32);
  static const danger = Color(0xFFC62828);
}

String formatArabicDate(DateTime date) {
  const months = [
    'يناير',
    'فبراير',
    'مارس',
    'إبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String formatDueInArabic(DateTime dueDate) {
  final today = DateTime.now();
  final todayDate = DateTime(today.year, today.month, today.day);
  final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
  final days = due.difference(todayDate).inDays;
  if (days == 0) return 'اليوم';
  if (days == 1) return 'غداً';
  if (days > 1) return 'خلال $days أيام';
  return 'متأخر ${days.abs()} يوم';
}

Color _parseHexColor(String value) {
  final hex = value.replaceAll('#', '');
  final buffer = StringBuffer();
  if (hex.length == 6) buffer.write('ff');
  buffer.write(hex);
  return Color(int.parse(buffer.toString(), radix: 16));
}

Color colorFromString(String? value, {Color fallback = AppColors.primary}) {
  if (value == null || value.trim().isEmpty) return fallback;
  final normalized = value.trim();
  if (normalized.startsWith('#')) {
    return _parseHexColor(normalized);
  }
  switch (normalized.toLowerCase()) {
    case 'orange':
      return Colors.orange;
    case 'blue':
      return Colors.blue;
    case 'purple':
      return Colors.purple;
    case 'green':
      return Colors.green;
    case 'red':
      return Colors.red;
    case 'grey':
    case 'gray':
      return Colors.grey;
    case 'teal':
      return Colors.teal;
    case 'brown':
      return Colors.brown;
    default:
      return fallback;
  }
}

IconData iconFromName(String? name) {
  switch (name) {
    case 'send_rounded':
      return Icons.send_rounded;
    case 'public':
      return Icons.public;
    case 'receipt_long':
      return Icons.receipt_long;
    case 'phone_android':
      return Icons.phone_android;
    case 'group_add':
      return Icons.group_add;
    case 'account_balance_wallet':
      return Icons.account_balance_wallet;
    case 'volunteer_activism':
      return Icons.volunteer_activism;
    case 'trending_up':
      return Icons.trending_up;
    case 'shopping_bag':
      return Icons.shopping_bag;
    case 'work':
      return Icons.work;
    case 'lightbulb':
      return Icons.lightbulb;
    case 'water_drop':
      return Icons.water_drop;
    case 'wifi':
      return Icons.wifi;
    case 'autorenew':
      return Icons.autorenew;
    case 'play_circle':
      return Icons.play_circle;
    case 'local_gas_station':
      return Icons.local_gas_station;
    default:
      return Icons.circle;
  }
}

String initialsFromName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty) return '';
  String firstChar(String value) =>
      value.isEmpty ? '' : String.fromCharCode(value.runes.first);
  if (parts.length == 1) return firstChar(parts.first);
  return '${firstChar(parts.first)}${firstChar(parts.last)}';
}

class ApiConfig {
  static String get baseUrl {
    const override = String.fromEnvironment('API_BASE_URL');
    if (override.isNotEmpty) return override;
    if (kIsWeb) return 'http://localhost:5208';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5208';
    }
    return 'http://localhost:5208';
  }
}

class AuthSession {
  final int userId;
  final String token;
  final String name;
  final String email;

  const AuthSession({
    required this.userId,
    required this.token,
    required this.name,
    required this.email,
  });
}

class AuthApi {
  AuthApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/auth/login');
    final response = await _client.post(
      uri,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return AuthSession(
      userId: data['userId'] as int? ?? 0,
      token: data['token'] as String? ?? '',
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
    );
  }

  void dispose() => _client.close();
}

class ApiClient {
  ApiClient({required AuthSession session, http.Client? client})
      : _session = session,
        _client = client ?? http.Client();

  final AuthSession _session;
  final http.Client _client;

  Future<DashboardData> fetchDashboard() async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/users/${_session.userId}/dashboard',
    );
    final response = await _client.get(uri, headers: _jsonHeaders());
    _ensureSuccess(response);
    return DashboardData.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<List<BillItem>> fetchBills() async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/users/${_session.userId}/bills',
    );
    final response = await _client.get(uri, headers: _jsonHeaders());
    _ensureSuccess(response);
    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((item) => BillItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<TransactionItem>> fetchTransactions({
    int page = 1,
    int pageSize = 10,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/transactions?userId=${_session.userId}&page=$page&pageSize=$pageSize',
    );
    final response = await _client.get(uri, headers: _jsonHeaders());
    _ensureSuccess(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>? ?? [];
    return items
        .map((item) => TransactionItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<TransactionItem> createTransfer(TransferPayload payload) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/transfers');
    final response = await _client.post(
      uri,
      headers: _jsonHeaders(),
      body: jsonEncode(payload.toJson()),
    );
    _ensureSuccess(response);
    return TransactionItem.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> payBill(int billId) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/bills/$billId/pay');
    final response = await _client.post(
      uri,
      headers: _jsonHeaders(),
      body: jsonEncode({'userId': _session.userId}),
    );
    _ensureSuccess(response);
  }

  void dispose() => _client.close();

  Map<String, String> _jsonHeaders() => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${_session.token}',
  };

  void _ensureSuccess(http.Response response) {
    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      throw Exception('HTTP $status: ${response.body}');
    }
  }
}

class UserProfile {
  final int id;
  final String name;
  final String email;
  final String phone;
  final bool isVip;
  final DateTime? createdAt;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.isVip,
    required this.createdAt,
  });

  String get firstName => name.split(' ').first;
  String get vipLabel => isVip ? 'عميل مميز' : 'عميل';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      isVip: json['isVip'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}

class SummaryData {
  final double totalBalance;
  final double income;
  final double expense;
  final double net;
  final double upcomingBillsTotal;

  const SummaryData({
    required this.totalBalance,
    required this.income,
    required this.expense,
    required this.net,
    required this.upcomingBillsTotal,
  });

  factory SummaryData.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic value) => value is num ? value.toDouble() : 0.0;
    return SummaryData(
      totalBalance: toDouble(json['totalBalance']),
      income: toDouble(json['income']),
      expense: toDouble(json['expense']),
      net: toDouble(json['net']),
      upcomingBillsTotal: toDouble(json['upcomingBillsTotal']),
    );
  }
}

class DashboardData {
  final UserProfile user;
  final SummaryData summary;
  final List<AccountItem> accounts;
  final List<CardItem> cards;
  final List<UpcomingBill> upcomingBills;
  final List<TransactionItem> recentTransactions;
  final List<Beneficiary> beneficiaries;
  final List<ServiceItem> services;

  const DashboardData({
    required this.user,
    required this.summary,
    required this.accounts,
    required this.cards,
    required this.upcomingBills,
    required this.recentTransactions,
    required this.beneficiaries,
    required this.services,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final accountsJson = json['accounts'] as List<dynamic>? ?? [];
    final cardsJson = json['cards'] as List<dynamic>? ?? [];
    final billsJson = json['upcomingBills'] as List<dynamic>? ?? [];
    final transactionsJson = json['recentTransactions'] as List<dynamic>? ?? [];
    final beneficiariesJson = json['beneficiaries'] as List<dynamic>? ?? [];
    final servicesJson = json['services'] as List<dynamic>? ?? [];
    return DashboardData(
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>? ?? {}),
      summary: SummaryData.fromJson(
        json['summary'] as Map<String, dynamic>? ?? {},
      ),
      accounts: accountsJson
          .asMap()
          .entries
          .map(
            (entry) => AccountItem.fromJson(
              entry.value as Map<String, dynamic>,
              index: entry.key,
            ),
          )
          .toList(),
      cards: cardsJson
          .map((item) => CardItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      upcomingBills: billsJson
          .map((item) => UpcomingBill.fromJson(item as Map<String, dynamic>))
          .toList(),
      recentTransactions: transactionsJson
          .map((item) => TransactionItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      beneficiaries: beneficiariesJson
          .map((item) => Beneficiary.fromJson(item as Map<String, dynamic>))
          .toList(),
      services: servicesJson
          .map((item) => ServiceItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class TransferPayload {
  final int userId;
  final int fromAccountId;
  final int beneficiaryId;
  final double amount;
  final String? note;

  const TransferPayload({
    required this.userId,
    required this.fromAccountId,
    required this.beneficiaryId,
    required this.amount,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'fromAccountId': fromAccountId,
    'beneficiaryId': beneficiaryId,
    'amount': amount,
    if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
  };
}

class TransactionItem {
  final int? id;
  final String title;
  final String subtitle;
  final double amount;
  final IconData icon;
  final Color color;
  final String date;
  final String? reference;
  final String? status;

  const TransactionItem({
    this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.icon,
    required this.color,
    required this.date,
    this.reference,
    this.status,
  });

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    final dateRaw = json['date'] as String?;
    final date =
        dateRaw != null ? formatArabicDate(DateTime.parse(dateRaw)) : '';
    final type = (json['type'] as String?)?.toLowerCase();
    final category = (json['category'] as String?)?.toLowerCase();
    String subtitleFromCategory() {
      if (json['description'] != null &&
          (json['description'] as String).trim().isNotEmpty) {
        return json['description'] as String;
      }
      switch (category) {
        case 'salary':
          return 'الراتب';
        case 'shopping':
          return 'تسوق إلكتروني';
        case 'transfer':
          return 'تحويل';
        case 'utilities':
          return 'فواتير';
        case 'bills':
          return 'مدفوعات';
        default:
          if (type == 'income') return 'دخل';
          if (type == 'expense') return 'مصروفات';
          return 'عملية مالية';
      }
    }

    return TransactionItem(
      id: json['id'] as int?,
      title: json['title'] as String? ?? '',
      subtitle: subtitleFromCategory(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      icon: iconFromName(json['iconName'] as String?),
      color: colorFromString(json['color'] as String?),
      date: date,
      reference: json['reference'] as String?,
      status: json['status'] as String?,
    );
  }
}

class AccountItem {
  final int id;
  final String name;
  final String iban;
  final double balance;
  final bool isPrimary;
  final Color color;
  final String currency;

  const AccountItem({
    required this.id,
    required this.name,
    required this.iban,
    required this.balance,
    required this.isPrimary,
    required this.color,
    required this.currency,
  });

  factory AccountItem.fromJson(Map<String, dynamic> json, {required int index}) {
    final isPrimary = json['isPrimary'] as bool? ?? false;
    return AccountItem(
      id: json['id'] as int? ?? index,
      name: json['name'] as String? ?? '',
      iban: json['iban'] as String? ?? '',
      balance: (json['balance'] as num?)?.toDouble() ?? 0,
      isPrimary: isPrimary,
      color: isPrimary ? AppColors.primary : const Color(0xFF1B8F6A),
      currency: json['currency'] as String? ?? 'SDG',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is AccountItem && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

class CardItem {
  final int id;
  final int accountId;
  final String number;
  final String holder;
  final String expiry;
  final String type;
  final List<Color> gradient;
  final bool isActive;

  const CardItem({
    required this.id,
    required this.accountId,
    required this.number,
    required this.holder,
    required this.expiry,
    required this.type,
    required this.gradient,
    this.isActive = true,
  });

  factory CardItem.fromJson(Map<String, dynamic> json) {
    return CardItem(
      id: json['id'] as int? ?? 0,
      accountId: json['accountId'] as int? ?? 0,
      number: json['maskedNumber'] as String? ?? '',
      holder: json['holderName'] as String? ?? '',
      expiry: json['expiry'] as String? ?? '',
      type: json['type'] as String? ?? '',
      gradient: [
        colorFromString(json['themeStart'] as String?,
            fallback: AppColors.primary),
        colorFromString(json['themeEnd'] as String?,
            fallback: AppColors.primaryDark),
      ],
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class ServiceItem {
  final int id;
  final String title;
  final IconData icon;
  final Color color;

  const ServiceItem({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
  });

  factory ServiceItem.fromJson(Map<String, dynamic> json) {
    return ServiceItem(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      icon: iconFromName(json['icon'] as String?),
      color: colorFromString(json['color'] as String?,
          fallback: AppColors.primary),
    );
  }
}

class UpcomingBill {
  final int id;
  final String name;
  final double amount;
  final String dueText;
  final IconData icon;
  final Color color;
  final DateTime? dueDate;

  const UpcomingBill(
    this.id,
    this.name,
    this.amount,
    this.dueText,
    this.icon,
    this.color,
    this.dueDate,
  );

  factory UpcomingBill.fromJson(Map<String, dynamic> json) {
    final dueRaw = json['dueDate'] as String?;
    final dueDate = dueRaw != null ? DateTime.tryParse(dueRaw) : null;
    return UpcomingBill(
      json['id'] as int? ?? 0,
      json['name'] as String? ?? '',
      (json['amount'] as num?)?.toDouble() ?? 0,
      dueDate != null ? formatDueInArabic(dueDate) : '',
      iconFromName(json['iconName'] as String?),
      colorFromString(json['color'] as String?, fallback: Colors.orange),
      dueDate,
    );
  }
}

class Beneficiary {
  final int id;
  final String name;
  final String bank;
  final String initials;
  final Color color;
  final String accountNumber;

  const Beneficiary({
    required this.id,
    required this.name,
    required this.bank,
    required this.initials,
    required this.color,
    required this.accountNumber,
  });

  factory Beneficiary.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as String? ?? '';
    return Beneficiary(
      id: json['id'] as int? ?? 0,
      name: name,
      bank: json['bankName'] as String? ?? '',
      initials: initialsFromName(name),
      color: colorFromString(json['color'] as String?,
          fallback: AppColors.primary),
      accountNumber: json['accountNumber'] as String? ?? '',
    );
  }
}

class BillItem {
  final int id;
  final String name;
  final double amount;
  final String dueDate;
  final IconData icon;
  final Color color;
  bool isPaid;
  final DateTime? dueDateRaw;

  BillItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.icon,
    required this.color,
    this.isPaid = false,
    this.dueDateRaw,
  });

  factory BillItem.fromJson(Map<String, dynamic> json) {
    final dueRaw = json['dueDate'] as String?;
    final dueDate = dueRaw != null ? DateTime.tryParse(dueRaw) : null;
    return BillItem(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      dueDate: dueDate != null ? formatArabicDate(dueDate) : '',
      icon: iconFromName(json['iconName'] as String?),
      color: colorFromString(json['color'] as String?, fallback: Colors.orange),
      isPaid: json['isPaid'] as bool? ?? false,
      dueDateRaw: dueDate,
    );
  }
}

class BankingApp extends StatefulWidget {
  const BankingApp({super.key});

  @override
  State<BankingApp> createState() => _BankingAppState();
}

class _BankingAppState extends State<BankingApp> {
  AuthSession? _session;

  void _handleLogin(AuthSession session) {
    setState(() => _session = session);
  }

  void _handleLogout() {
    setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'SA'),
      supportedLocales: const [Locale('ar', 'SA'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: baseTheme.copyWith(
        scaffoldBackgroundColor: AppColors.background,
        textTheme: GoogleFonts.cairoTextTheme(baseTheme.textTheme).apply(
          bodyColor: AppColors.textDark,
          displayColor: AppColors.textDark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.card,
          hintStyle: const TextStyle(color: AppColors.textMuted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: AppColors.card,
          selectedColor: AppColors.primary,
          labelStyle: const TextStyle(color: AppColors.textDark),
          secondaryLabelStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      home: _session == null
          ? LoginScreen(onLogin: _handleLogin)
          : BankingHomePage(session: _session!, onLogout: _handleLogout),
    );
  }
}

class LoginScreen extends StatefulWidget {
  final ValueChanged<AuthSession> onLogin;

  const LoginScreen({super.key, required this.onLogin});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'user1@example.com');
  final _passwordController = TextEditingController(text: 'Pass@1234');
  final AuthApi _authApi = AuthApi();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _authApi.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final session = await _authApi.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      widget.onLogin(session);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = 'فشل تسجيل الدخول. تحقق من البيانات.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.account_balance, size: 60, color: AppColors.primary),
                const SizedBox(height: 12),
                const Text(
                  'تسجيل الدخول',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'أدخل بياناتك للوصول إلى حسابك المصرفي',
                  style: TextStyle(color: AppColors.textMuted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textAlign: TextAlign.right,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.email),
                          hintText: 'البريد الإلكتروني',
                        ),
                        validator: (value) =>
                            value == null || value.isEmpty ? 'أدخل البريد الإلكتروني' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        textAlign: TextAlign.right,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.lock),
                          hintText: 'كلمة المرور',
                        ),
                        validator: (value) =>
                            value == null || value.isEmpty ? 'أدخل كلمة المرور' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'افتراضي: mustafa@example.com / Pass@1234 - أو user1@example.com عند الـ Seed الثقيل',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'دخول',
                            style: TextStyle(color: Colors.white),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BankingHomePage extends StatefulWidget {
  final AuthSession session;
  final VoidCallback onLogout;

  const BankingHomePage({
    super.key,
    required this.session,
    required this.onLogout,
  });

  @override
  State<BankingHomePage> createState() => _BankingHomePageState();
}

class _BankingHomePageState extends State<BankingHomePage> {
  late ApiClient _api;
  int _selectedIndex = 0;
  double balance = 0;
  bool _isLoading = true;
  String? _error;
  UserProfile? _user;
  SummaryData? _summary;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _filterType = 'الكل';

  List<AccountItem> _accounts = [];
  List<CardItem> _cards = [];
  List<ServiceItem> _services = [];
  List<UpcomingBill> _upcomingBills = [];
  List<Beneficiary> _beneficiaries = [];
  List<BillItem> _bills = [];
  List<TransactionItem> transactions = [];

  @override
  void initState() {
    super.initState();
    _api = ApiClient(session: widget.session);
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final dashboard = await _api.fetchDashboard();
      final bills = await _api.fetchBills();
      if (!mounted) return;
      setState(() {
        _user = dashboard.user;
        _summary = dashboard.summary;
        balance = dashboard.summary.totalBalance;
        _accounts = dashboard.accounts;
        _cards = dashboard.cards;
        _services = dashboard.services;
        _upcomingBills = dashboard.upcomingBills;
        _beneficiaries = dashboard.beneficiaries;
        transactions = dashboard.recentTransactions;
        _bills = bills;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر الاتصال بالخادم. تأكد من تشغيل الـ API.';
        _isLoading = false;
      });
    }
  }

  Future<TransactionItem?> _handleTransfer(TransferPayload payload) async {
    try {
      final transaction = await _api.createTransfer(payload);
      await _refreshAfterAction();
      return transaction;
    } catch (error) {
      if (mounted) {
        _showErrorSnack('فشل التحويل. حاول مرة أخرى.');
      }
      return null;
    }
  }

  Future<bool> _handlePayBill(BillItem bill) async {
    try {
      await _api.payBill(bill.id);
      await _refreshAfterAction();
      return true;
    } catch (error) {
      if (mounted) {
        _showErrorSnack('فشل سداد الفاتورة. حاول مرة أخرى.');
      }
      return false;
    }
  }

  Future<void> _refreshAfterAction() async {
    try {
      final dashboard = await _api.fetchDashboard();
      final bills = await _api.fetchBills();
      if (!mounted) return;
      setState(() {
        _user = dashboard.user;
        _summary = dashboard.summary;
        balance = dashboard.summary.totalBalance;
        _accounts = dashboard.accounts;
        _cards = dashboard.cards;
        _services = dashboard.services;
        _upcomingBills = dashboard.upcomingBills;
        _beneficiaries = dashboard.beneficiaries;
        transactions = dashboard.recentTransactions;
        _bills = bills;
      });
    } catch (_) {
      if (mounted) {
        _showErrorSnack('تعذر تحديث البيانات الآن.');
      }
    }
  }

  void _showErrorSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<TransactionItem> get _filteredTransactions {
    var filtered = transactions;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (t) =>
                t.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                t.subtitle.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }

    if (_filterType != 'الكل') {
      filtered = filtered.where((t) {
        if (_filterType == 'الدخل') return t.amount > 0;
        if (_filterType == 'المصروفات') return t.amount < 0;
        return true;
      }).toList();
    }

    return filtered;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _api.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _goToTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  void _openCardsScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CardsScreen(cards: _cards),
      ),
    );
  }

  void _openQrScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const InfoScreen(
          title: 'دفع QR',
          message: 'امسح رمز QR لإتمام الدفع بشكل سريع وآمن.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadAll,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: const Text(
                    'إعادة المحاولة',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final screens = [
      _buildHomeScreen(),
      TransferScreen(
        accounts: _accounts,
        beneficiaries: _beneficiaries,
        userId: widget.session.userId,
        onTransfer: _handleTransfer,
      ),
      BillsScreen(bills: _bills, onPay: _handlePayBill),
      MoreScreen(user: _user, onLogout: widget.onLogout),
    ];

    return Scaffold(
      body: screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.send), label: 'تحويل'),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'مدفوعات',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.grid_view), label: 'المزيد'),
        ],
      ),
    );
  }

  Widget _buildHomeScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeroHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    _buildBalanceCard(),
                    const SizedBox(height: 16),
                    _buildInsightsCard(),
                    const SizedBox(height: 16),
                    _buildQuickActions(),
                    const SizedBox(height: 20),
                    _buildAccountsSection(),
                    const SizedBox(height: 20),
                    _buildCardsSection(),
                    const SizedBox(height: 20),
                    _buildServiceGrid(),
                    const SizedBox(height: 20),
                    _buildUpcomingBills(),
                    const SizedBox(height: 20),
                    _buildSearchAndFilters(),
                    const SizedBox(height: 12),
                    _buildTransactionsHeader(),
                    const SizedBox(height: 10),
                    _buildTransactionsList(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مرحباً، ${_user?.firstName ?? 'عميلنا'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'آخر دخول: اليوم 09:40',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const InfoScreen(
                            title: 'دفع QR',
                            message: 'امسح رمز QR لإتمام الدفع مباشرة.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.qr_code_scanner,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const InfoScreen(
                            title: 'الإشعارات',
                            message: 'ستظهر إشعاراتك المهمة هنا.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.notifications_none,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'digital app bank',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'إدارة أموالك بثقة ووضوح',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard() {
    AccountItem? primaryAccount;
    if (_accounts.isNotEmpty) {
      primaryAccount =
          _accounts.firstWhere((a) => a.isPrimary, orElse: () => _accounts.first);
    }
    final ibanText = primaryAccount?.iban ?? 'SA23 0000 0000 0000 1234';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'الرصيد الإجمالي',
                style: TextStyle(fontSize: 14, color: AppColors.textMuted),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'حساب رئيسي',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'SDG ${balance.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildBalanceMeta('متاح', 'SDG 19,850.50'),
              _buildBalanceMeta('محجوز', 'SDG 650.25'),
              _buildBalanceMeta('نقاط', '1,250'),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'IBAN: $ibanText',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: ibanText));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ رقم الآيبان')),
                  );
                },
                icon: const Icon(
                  Icons.copy,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildPrimaryAction(
                  label: 'تحويل',
                  icon: Icons.send_rounded,
                  onTap: () => _goToTab(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildSecondaryAction(
                  label: 'سداد',
                  icon: Icons.receipt_long,
                  onTap: () => _goToTab(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceMeta(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildPrimaryAction({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }

  Widget _buildSecondaryAction({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }

  Map<String, double> _calculateSummary() {
    if (_summary != null) {
      return {
        'income': _summary!.income,
        'expense': _summary!.expense,
        'net': _summary!.net,
      };
    }
    final income = transactions
        .where((t) => t.amount > 0)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final expense = transactions
        .where((t) => t.amount < 0)
        .fold<double>(0, (sum, t) => sum + t.amount.abs());
    final net = income - expense;
    return {'income': income, 'expense': expense, 'net': net};
  }

  Widget _buildInsightsCard() {
    final summary = _calculateSummary();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ملخص الشهر',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem(
                label: 'الدخل',
                value: summary['income'] ?? 0,
                color: AppColors.success,
                icon: Icons.trending_up,
              ),
              _buildSummaryItem(
                label: 'المصروفات',
                value: summary['expense'] ?? 0,
                color: AppColors.danger,
                icon: Icons.trending_down,
              ),
              _buildSummaryItem(
                label: 'الصافي',
                value: summary['net'] ?? 0,
                color: AppColors.primary,
                icon: Icons.balance,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required double value,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),
        Text(
          'SDG ${value.toStringAsFixed(2)}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الإجراءات السريعة',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildQuickActionItem(
              icon: Icons.send_rounded,
              label: 'تحويل سريع',
              color: AppColors.primary,
              onTap: () => _goToTab(1),
            ),
            _buildQuickActionItem(
              icon: Icons.receipt_long,
              label: 'سداد',
              color: AppColors.accent,
              onTap: () => _goToTab(2),
            ),
            _buildQuickActionItem(
              icon: Icons.credit_card,
              label: 'بطاقاتي',
              color: const Color(0xFF22303E),
              onTap: _openCardsScreen,
            ),
            _buildQuickActionItem(
              icon: Icons.qr_code_scanner,
              label: 'دفع QR',
              color: const Color(0xFF2B7CD3),
              onTap: _openQrScreen,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 70,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'حساباتي',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _accounts.length,
            itemBuilder: (context, index) {
              final account = _accounts[index];
              return Container(
                width: 230,
                margin: EdgeInsets.only(
                  right: index == _accounts.length - 1 ? 0 : 12,
                ),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          account.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (account.isPrimary)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: account.color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'رئيسي',
                              style: TextStyle(
                                color: account.color,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      account.iban,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'SDG ${account.balance.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: account.color,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCardsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'بطاقاتي',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _cards.length,
            itemBuilder: (context, index) {
              final card = _cards[index];
              return Container(
                width: 260,
                margin: EdgeInsets.only(
                  right: index == _cards.length - 1 ? 0 : 12,
                ),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: card.gradient,
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.type,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      card.number,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          card.holder,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          card.expiry,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildServiceGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الخدمات الرقمية',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.9,
          ),
          itemCount: _services.length,
          itemBuilder: (context, index) {
            final service = _services[index];
            return GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InfoScreen(
                      title: service.title,
                      message: 'تم فتح خدمة "${service.title}" بنجاح.',
                    ),
                  ),
                );
              },
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: service.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(service.icon, color: service.color, size: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    service.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildUpcomingBills() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'المدفوعات القادمة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => _goToTab(2),
              child: const Text(
                'عرض الكل',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _upcomingBills.length,
            itemBuilder: (context, index) {
              final bill = _upcomingBills[index];
              return Container(
                width: 180,
                margin: EdgeInsets.only(
                  right: index == _upcomingBills.length - 1 ? 0 : 12,
                ),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: bill.color.withOpacity(0.1),
                          child: Icon(bill.icon, size: 16, color: bill.color),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            bill.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'SDG ${bill.amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bill.dueText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilters() {
    const filters = ['الكل', 'الدخل', 'المصروفات'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          textAlign: TextAlign.right,
          onChanged: (value) {
            setState(() => _searchQuery = value);
          },
          decoration: InputDecoration(
            hintText: 'ابحث عن عملية أو اسم مستلم',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          children: filters.map((filter) {
            final isSelected = _filterType == filter;
            return ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (_) {
                setState(() => _filterType = filter);
              },
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppColors.textDark,
              ),
              backgroundColor: AppColors.card,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTransactionsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'آخر العمليات',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TransactionsScreen(items: transactions),
              ),
            );
          },
          child: const Text(
            'عرض الكل',
            style: TextStyle(color: AppColors.primary),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsList() {
    final items = _filteredTransactions;
    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'لا توجد عمليات مطابقة لبحثك.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final t = items[index];
        return _buildTransactionItem(t);
      },
    );
  }

  Widget _buildTransactionItem(TransactionItem t) {
    final isPositive = t.amount > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: t.color.withOpacity(0.12),
            child: Icon(t.icon, color: t.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${t.subtitle} • ${t.date}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'SDG ${t.amount.abs().toStringAsFixed(2)}',
            style: TextStyle(
              color: isPositive ? AppColors.success : AppColors.danger,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class TransferScreen extends StatefulWidget {
  final List<AccountItem> accounts;
  final List<Beneficiary> beneficiaries;
  final int userId;
  final Future<TransactionItem?> Function(TransferPayload payload) onTransfer;

  const TransferScreen({
    super.key,
    required this.accounts,
    required this.beneficiaries,
    required this.userId,
    required this.onTransfer,
  });

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  AccountItem? _selectedAccount;
  Beneficiary? _selectedBeneficiary;
  bool _isInstant = true;
  bool _isLoading = false;

  void _syncSelections() {
    if (widget.accounts.isEmpty) {
      _selectedAccount = null;
    } else if (_selectedAccount == null ||
        !widget.accounts.any((a) => a.id == _selectedAccount!.id)) {
      _selectedAccount = widget.accounts.first;
    }

    if (widget.beneficiaries.isEmpty) {
      _selectedBeneficiary = null;
    } else if (_selectedBeneficiary == null ||
        !widget.beneficiaries
            .any((b) => b.id == _selectedBeneficiary!.id)) {
      _selectedBeneficiary = widget.beneficiaries.first;
    }
  }

  @override
  void initState() {
    super.initState();
    _syncSelections();
  }

  @override
  void didUpdateWidget(covariant TransferScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accounts != widget.accounts ||
        oldWidget.beneficiaries != widget.beneficiaries) {
      setState(_syncSelections);
    }
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _performTransfer() async {
    if (!_formKey.currentState!.validate()) return;
    final account = _selectedAccount;
    if (account == null) {
      _showSnack('يرجى اختيار الحساب');
      return;
    }
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      _showSnack('يرجى إدخال مبلغ صحيح');
      return;
    }
    final recipientName = _recipientController.text.trim();
    Beneficiary? beneficiary = _selectedBeneficiary;
    if (beneficiary == null || beneficiary.name != recipientName) {
      beneficiary = widget.beneficiaries.firstWhere(
        (b) => b.name.trim() == recipientName,
        orElse: () => Beneficiary(
          id: 0,
          name: '',
          bank: '',
          initials: '',
          color: AppColors.primary,
          accountNumber: '',
        ),
      );
      if (beneficiary.id == 0) {
        _showSnack('يرجى اختيار مستفيد من القائمة');
        return;
      }
    }

    setState(() => _isLoading = true);
    final payload = TransferPayload(
      userId: widget.userId,
      fromAccountId: account.id,
      beneficiaryId: beneficiary.id,
      amount: amount,
      note: _noteController.text.trim(),
    );
    final result = await widget.onTransfer(payload);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result == null) return;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم التحويل بنجاح: SDG ${amount.toStringAsFixed(2)}'),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('تحويل الأموال'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAccountSelector(),
              const SizedBox(height: 16),
              _buildBeneficiaries(),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildInputField(
                      controller: _recipientController,
                      label: 'المستلم',
                      hint: 'أدخل اسم المستلم',
                      icon: Icons.person,
                      validator: (value) =>
                          value!.isEmpty ? 'يرجى إدخال اسم المستلم' : null,
                    ),
                    const SizedBox(height: 16),
                    _buildInputField(
                      controller: _amountController,
                      label: 'المبلغ',
                      hint: '0.00',
                      icon: Icons.attach_money,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        if (value!.isEmpty) return 'يرجى إدخال المبلغ';
                        final amount = double.tryParse(value);
                        if (amount == null) return 'يرجى إدخال مبلغ صحيح';
                        if (amount <= 0)
                          return 'يجب أن يكون المبلغ أكبر من صفر';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildInputField(
                      controller: _noteController,
                      label: 'ملاحظة (اختياري)',
                      hint: 'أدخل ملاحظة',
                      icon: Icons.note,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'تحويل فوري',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Switch(
                            value: _isInstant,
                            activeColor: AppColors.primary,
                            onChanged: (value) {
                              setState(() => _isInstant = value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _performTransfer,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                'إرسال التحويل',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'الحساب المصدر',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AccountItem>(
            value: _selectedAccount,
            items: widget.accounts
                .map(
                  (account) => DropdownMenuItem(
                    value: account,
                    child: Text('${account.name} • ${account.iban}'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() => _selectedAccount = value);
            },
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.account_balance_wallet),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBeneficiaries() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('المستفيدون', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: widget.beneficiaries.length,
            itemBuilder: (context, index) {
              final beneficiary = widget.beneficiaries[index];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedBeneficiary = beneficiary;
                    _recipientController.text = beneficiary.name;
                  });
                },
                child: Container(
                  width: 90,
                  margin: EdgeInsets.only(
                    right: index == widget.beneficiaries.length - 1 ? 0 : 12,
                  ),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        backgroundColor: beneficiary.color.withOpacity(0.15),
                        child: Text(
                          beneficiary.initials,
                          style: TextStyle(
                            color: beneficiary.color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        beneficiary.name.split(' ').first,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        beneficiary.bank,
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}

class BillsScreen extends StatefulWidget {
  final List<BillItem> bills;
  final Future<bool> Function(BillItem bill) onPay;

  const BillsScreen({super.key, required this.bills, required this.onPay});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  late List<BillItem> _localBills;
  int? _payingBillId;

  @override
  void initState() {
    super.initState();
    _localBills = widget.bills
        .map(
          (bill) => BillItem(
            id: bill.id,
            name: bill.name,
            amount: bill.amount,
            dueDate: bill.dueDate,
            icon: bill.icon,
            color: bill.color,
            isPaid: bill.isPaid,
            dueDateRaw: bill.dueDateRaw,
          ),
        )
        .toList();
  }

  @override
  void didUpdateWidget(covariant BillsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bills != widget.bills) {
      _localBills = widget.bills
          .map(
            (bill) => BillItem(
              id: bill.id,
              name: bill.name,
              amount: bill.amount,
              dueDate: bill.dueDate,
              icon: bill.icon,
              color: bill.color,
              isPaid: bill.isPaid,
              dueDateRaw: bill.dueDateRaw,
            ),
          )
          .toList();
    }
  }

  Future<void> _payBill(BillItem bill) async {
    if (bill.isPaid || _payingBillId == bill.id) return;
    setState(() => _payingBillId = bill.id);
    final success = await widget.onPay(bill);
    if (!mounted) return;
    setState(() => _payingBillId = null);
    if (success) {
      setState(() => bill.isPaid = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم سداد فاتورة ${bill.name} بنجاح')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('سداد المدفوعات')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'إجمالي المدفوعات القادمة',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'SDG ${_localBills.where((b) => !b.isPaid).fold<double>(0, (sum, b) => sum + b.amount).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'قائمة الفواتير',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: _localBills.length,
                  itemBuilder: (context, index) {
                    final bill = _localBills[index];
                    final isPaying = _payingBillId == bill.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: bill.color.withOpacity(0.1),
                            child: Icon(bill.icon, color: bill.color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bill.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'تاريخ الاستحقاق: ${bill.dueDate}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'SDG ${bill.amount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ElevatedButton(
                                onPressed: (bill.isPaid || isPaying)
                                    ? null
                                    : () => _payBill(bill),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: bill.isPaid
                                      ? Colors.grey
                                      : AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                ),
                                child: isPaying
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        bill.isPaid ? 'تم الدفع' : 'سداد',
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TransactionsScreen extends StatelessWidget {
  final List<TransactionItem> items;

  const TransactionsScreen({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('كل العمليات')),
      body: SafeArea(
        child: items.isEmpty
            ? const Center(
                child: Text(
                  'لا توجد عمليات حالياً',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final t = items[index];
                  return _buildTransactionCard(t);
                },
              ),
      ),
    );
  }

  Widget _buildTransactionCard(TransactionItem t) {
    final isPositive = t.amount > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: t.color.withOpacity(0.12),
            child: Icon(t.icon, color: t.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${t.subtitle} • ${t.date}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
                if (t.reference != null && t.reference!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'مرجع: ${t.reference}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'SDG ${t.amount.abs().toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isPositive ? AppColors.success : AppColors.danger,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (t.status ?? 'Completed') == 'Completed'
                      ? AppColors.success.withOpacity(0.1)
                      : AppColors.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  t.status ?? 'Completed',
                  style: TextStyle(
                    fontSize: 10,
                    color: (t.status ?? 'Completed') == 'Completed'
                        ? AppColors.success
                        : AppColors.accent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CardsScreen extends StatelessWidget {
  final List<CardItem> cards;

  const CardsScreen({super.key, required this.cards});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('بطاقاتي')),
      body: SafeArea(
        child: cards.isEmpty
            ? const Center(
                child: Text(
                  'لا توجد بطاقات حالياً',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: cards.length,
                itemBuilder: (context, index) {
                  final card = cards[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: card.gradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.type,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          card.number,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              card.holder,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              card.expiry,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class MoreScreen extends StatelessWidget {
  final UserProfile? user;
  final VoidCallback onLogout;

  const MoreScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('المزيد')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildProfileHeader(),
              const SizedBox(height: 20),
              _buildMenuSection(context, 'الخدمات الشخصية', [
                _MenuItem('الملف الشخصي', Icons.person),
                _MenuItem('الإعدادات', Icons.settings),
                _MenuItem('إدارة البطاقات', Icons.credit_card),
                _MenuItem('الأمان والخصوصية', Icons.security),
              ]),
              const SizedBox(height: 16),
              _buildMenuSection(context, 'الدعم', [
                _MenuItem('مركز المساعدة', Icons.help_outline),
                _MenuItem('الشكاوى والمقترحات', Icons.chat_bubble_outline),
                _MenuItem('عن التطبيق', Icons.info_outline),
              ]),
              const SizedBox(height: 16),
              _buildLogoutTile(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final displayName = user?.name ?? 'مصطفى أحمد';
    final displayEmail = user?.email ?? 'mustafa@example.com';
    final vipLabel = user?.vipLabel ?? 'عميل مميز';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                displayEmail,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Text(
                vipLabel,
                style: const TextStyle(color: AppColors.primary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection(
    BuildContext context,
    String title,
    List<_MenuItem> items,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...items.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withOpacity(0.1),
                child: Icon(item.icon, color: AppColors.primary),
              ),
              title: Text(
                item.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: const Icon(
                Icons.arrow_back_ios,
                size: 16,
                color: AppColors.textMuted,
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InfoScreen(title: item.title),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutTile(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: AppColors.danger.withOpacity(0.1),
          child: const Icon(Icons.logout, color: AppColors.danger),
        ),
        title: const Text(
          'تسجيل الخروج',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.danger,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_back_ios,
          size: 16,
          color: AppColors.textMuted,
        ),
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('تسجيل الخروج'),
              content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onLogout();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم تسجيل الخروج بنجاح')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  child: const Text(
                    'تسجيل الخروج',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class InfoScreen extends StatelessWidget {
  final String title;
  final String message;

  const InfoScreen({
    super.key,
    required this.title,
    this.message = 'هذه الميزة قيد التطوير وسيتم تفعيلها قريباً.',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.info_outline, size: 48, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  final String title;
  final IconData icon;

  const _MenuItem(this.title, this.icon);
}
