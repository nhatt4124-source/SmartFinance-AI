import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfinance_ai/core/constants/app_constants.dart';
import 'package:smartfinance_ai/main.dart';
import 'package:smartfinance_ai/providers/auth_provider.dart';
import 'package:smartfinance_ai/providers/budget_provider.dart';
import 'package:smartfinance_ai/providers/category_provider.dart';
import 'package:smartfinance_ai/providers/savings_provider.dart';
import 'package:smartfinance_ai/providers/theme_provider.dart';
import 'package:smartfinance_ai/providers/transaction_provider.dart';
import 'package:smartfinance_ai/providers/ai_analytics_provider.dart';
import 'package:smartfinance_ai/screens/splash_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SmartFinanceApp launches and renders SplashScreen properly', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => CategoryProvider()),
          ChangeNotifierProvider(create: (_) => TransactionProvider()),
          ChangeNotifierProvider(create: (_) => BudgetProvider()),
          ChangeNotifierProvider(create: (_) => SavingsProvider()),
          ChangeNotifierProvider(create: (_) => AIAnalyticsProvider()),
        ],
        child: const SmartFinanceApp(),
      ),
    );

    // Kiểm tra hiển thị màn hình Splash và tên ứng dụng
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.appTagline), findsOneWidget);

    // Chờ timer của SplashScreen hoàn tất chuyển cảnh
    await tester.pumpAndSettle(const Duration(milliseconds: 1500));
  });
}
