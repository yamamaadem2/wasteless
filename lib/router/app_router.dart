import 'package:go_router/go_router.dart';
import '../screens/splash_screen.dart';
import '../screens/role_selection_screen.dart';
import '../screens/login_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/business_reg_step1.dart';
import '../screens/business_reg_step2.dart';
import '../screens/business_reg_step3.dart';
import '../screens/business_reg_step4.dart';
import '../screens/customer/customer_reg_step1.dart';
import '../screens/customer/customer_reg_step2.dart';
import '../screens/customer/customer_reg_step3.dart';
import '../screens/charity/charity_reg_step1.dart';
import '../screens/charity/charity_reg_step2.dart';
import '../screens/charity/charity_reg_step3.dart';
import '../screens/registration_success_screen.dart';
// Business screens - will be created
import '../screens/business/business_home.dart';
import '../screens/business/business_dashboard.dart';
import '../screens/business/add_surplus_item.dart';
import '../screens/business/business_settings.dart';
import '../screens/business/business_menu_items_screen.dart';
import '../screens/business/predictions_screen.dart';
// Customer screens - will be created
import '../screens/customer/customer_home.dart';
import '../screens/customer/business_detail.dart';
import '../screens/customer/cart_screen.dart';
import '../screens/customer/checkout_screen.dart';
import '../screens/customer/customer_settings.dart';
// Charity screens
import '../screens/charity/charity_home.dart';
import '../screens/charity/charity_history.dart';
import '../screens/charity/charity_settings.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    // Auth routes
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/role-select',
      builder: (context, state) => const RoleSelectionScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    // Business registration routes
    GoRoute(
      path: '/register/business/1',
      builder: (context, state) => const BusinessRegStep1(),
    ),
    GoRoute(
      path: '/register/business/2',
      builder: (context, state) => const BusinessRegStep2(),
    ),
    GoRoute(
      path: '/register/business/3',
      builder: (context, state) => const BusinessRegStep3(),
    ),
    GoRoute(
      path: '/register/business/4',
      builder: (context, state) => const BusinessRegStep4(),
    ),
    // Customer registration routes
    GoRoute(
      path: '/register/customer/1',
      builder: (context, state) => const CustomerRegStep1(),
    ),
    GoRoute(
      path: '/register/customer/2',
      builder: (context, state) => const CustomerRegStep2(),
    ),
    GoRoute(
      path: '/register/customer/3',
      builder: (context, state) => const CustomerRegStep3(),
    ),
    // Charity registration routes
    GoRoute(
      path: '/register/charity/1',
      builder: (context, state) => const CharityRegStep1(),
    ),
    GoRoute(
      path: '/register/charity/2',
      builder: (context, state) => const CharityRegStep2(),
    ),
    GoRoute(
      path: '/register/charity/3',
      builder: (context, state) => const CharityRegStep3(),
    ),
    // Success screen
    GoRoute(
      path: '/success',
      builder: (context, state) => const RegistrationSuccessScreen(),
    ),
    // Business routes
    GoRoute(
      path: '/business/home',
      builder: (context, state) => const BusinessHome(),
    ),
    GoRoute(
      path: '/business/dashboard',
      builder: (context, state) => const BusinessDashboard(),
    ),
    GoRoute(
      path: '/business/add-surplus',
      builder: (context, state) => const AddSurplusItem(),
    ),
    GoRoute(
      path: '/business/settings',
      builder: (context, state) => const BusinessSettings(),
    ),
    GoRoute(
      path: '/business/menu-items',
      builder: (context, state) => const BusinessMenuItemsScreen(),
    ),
    GoRoute(
      path: '/business/predictions',
      builder: (context, state) => const PredictionsScreen(),
    ),
    // Customer routes
    GoRoute(
      path: '/customer/home',
      builder: (context, state) => const CustomerHome(),
    ),
    GoRoute(
      path: '/customer/business/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return BusinessDetail(businessId: id);
      },
    ),
    GoRoute(
      path: '/customer/cart',
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: '/customer/checkout',
      builder: (context, state) => const CheckoutScreen(),
    ),
    GoRoute(
      path: '/customer/settings',
      builder: (context, state) => const CustomerSettings(),
    ),
    // Charity routes
    GoRoute(
      path: '/charity/home',
      builder: (context, state) => const CharityHome(),
    ),
    GoRoute(
      path: '/charity/history',
      builder: (context, state) => const CharityHistory(),
    ),
    GoRoute(
      path: '/charity/settings',
      builder: (context, state) => const CharitySettings(),
    ),
  ],
);
