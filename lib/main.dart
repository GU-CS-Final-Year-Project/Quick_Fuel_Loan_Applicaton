import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'providers/auth_provider.dart';
import 'providers/data_cache_provider.dart';
import 'screens/onboarding/onboarding_screen.dart'; // Import Onboarding
import 'screens/user/home_dashboard.dart';
import 'screens/user/fuel_request.dart';
import 'screens/user/voucher_screen.dart';
import 'screens/user/repayment_screen.dart';
import 'screens/user/transaction_history.dart';
import 'screens/user/support_chat.dart';
import 'screens/user/maps_screen.dart';
import 'screens/user/account_screen.dart';
import 'screens/user/rider_stage_view.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/admin/admin_users_list.dart';
import 'screens/admin/admin_rider_register.dart';
import 'screens/admin/admin_rider_map.dart';
import 'screens/admin/admin_loan_requests.dart';
import 'screens/admin/admin_bikes_list.dart';
import 'screens/admin/admin_bike_register.dart';
import 'screens/admin/admin_stations_list.dart';
import 'screens/admin/admin_station_register.dart';
import 'screens/admin/admin_stages_list.dart';
import 'screens/admin/admin_stage_register.dart';
import 'screens/admin/admin_guarantors_list.dart';
import 'screens/admin/admin_guarantor_register.dart';
import 'screens/admin/admin_settings.dart';
import 'screens/admin/admin_roles_list.dart';
import 'screens/admin/admin_system_users_list.dart';
import 'screens/admin/admin_system_user_register.dart';
import 'screens/admin/admin_messages_list.dart';
import 'screens/admin/admin_role_register.dart';
import 'screens/admin/admin_rider_chat.dart';
import 'screens/admin/admin_payments_list.dart';
import 'screens/admin/admin_station_staff_list.dart';
import 'screens/admin/admin_fueled_riders.dart';
import 'screens/admin/admin_config_list.dart';
import 'screens/admin/admin_grant_access.dart';
import 'screens/admin/admin_record_payment.dart';
import 'screens/attendant/scan_screen.dart';
import 'screens/attendant/attendant_riders_screen.dart';
import 'screens/attendant/attendant_messages_screen.dart';
import 'screens/attendant/attendant_dashboard.dart';

import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';

import 'package:shared_preferences/shared_preferences.dart'; // Import Shared Preferences

import 'screens/onboarding/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final onboardingComplete = prefs.getBool('onboardingComplete') ?? false;

  runApp(
    JazaFuelApp(initialRoute: onboardingComplete ? '/splash' : '/onboarding'),
  );
}

class JazaFuelApp extends StatelessWidget {
  final String initialRoute;
  const JazaFuelApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DataCacheProvider()),
      ],
      child: MaterialApp(
        title: 'Jaza Fuel',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          // Purple Theme
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6A1B9A), // Purple 800
            primary: const Color(0xFF6A1B9A),
            secondary: const Color(0xFFAB47BC), // Purple 400
          ),
          useMaterial3: true,
          // Apply Poppins font globally - fonts load asynchronously for better performance
          textTheme: GoogleFonts.poppinsTextTheme(),
          fontFamily: GoogleFonts.poppins().fontFamily,
        ),
        initialRoute: initialRoute, // Dynamic initial route
        routes: {
          '/splash': (context) => const SplashScreen(),
          '/onboarding': (context) => const OnboardingScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/': (context) => const HomeDashboard(),
          '/request': (context) => const FuelRequest(),
          '/voucher': (context) => const VoucherScreen(),
          '/repay': (context) => const RepaymentScreen(),
          '/repayment': (context) => const RepaymentScreen(), // Alias for /repay
          '/history': (context) => const TransactionHistory(),
          '/support': (context) => const SupportChat(),
          '/maps': (context) => const MapsScreen(),
          '/account': (context) => const AccountScreen(),
          '/rider/stage': (context) => const RiderStageView(),
          // Admin Routes
          '/admin/dashboard': (context) => const AdminDashboard(),
          '/admin/users': (context) => const AdminUsersList(),
          '/admin/register_rider': (context) => const AdminRiderRegister(),
          '/admin/map': (context) => const AdminRiderMap(),
          '/admin/loans': (context) => const AdminLoanRequests(),
          '/admin/bikes': (context) => const AdminBikesList(),
          '/admin/register_bike': (context) => const AdminBikeRegister(),
          '/admin/stations': (context) => const AdminStationsList(),
          '/admin/register_station': (context) => const AdminStationRegister(),
          '/admin/stages': (context) => const AdminStagesList(),
          '/admin/register_stage': (context) => const AdminStageRegister(),
          '/admin/guarantors': (context) => const AdminGuarantorsList(),
          '/admin/register_guarantor': (context) => const AdminGuarantorRegister(),
          '/admin/settings': (context) => const AdminSettingsScreen(),
          '/admin/roles': (context) => const AdminRolesList(),
          '/admin/system_users': (context) => const AdminSystemUsersList(),
          '/admin/register_system_user': (context) =>
              const AdminSystemUserRegister(),
          '/admin/messages': (context) => const AdminMessagesList(),
          '/admin/register_role': (context) => const AdminRoleRegister(),
          '/admin/support/chat': (context) => const AdminRiderChat(),
          '/admin/payments': (context) => const AdminPaymentsList(),
          '/admin/station_staff': (context) => const AdminStationStaffList(),
          '/admin/fueled_riders': (context) => const AdminFueledRiders(),
          '/admin/grant_access': (context) => const AdminGrantAccess(),
          '/admin/record_payment': (context) => const AdminRecordPayment(),
          '/admin/fuel_types': (context) => const AdminConfigList(
                title: 'Fuel Types',
                apiEndpoint: 'fuel-types',
                icon: LucideIcons.droplet,
              ),
          '/admin/payment_methods': (context) => const AdminConfigList(
                title: 'Payment Methods',
                apiEndpoint: 'payment-methods',
                icon: LucideIcons.creditCard,
              ),
          // Attendant Routes
          '/attendant/dashboard': (context) => const AttendantDashboard(),
          '/attendant/scan': (context) => const FuelAttendantScanScreen(),
          '/attendant/riders': (context) => const AttendantRidersScreen(),
          '/attendant/messages': (context) => const AttendantMessagesScreen(),
        },
      ),
    );
  }
}
