import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/registration_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/surplus_item_provider.dart';
import 'providers/donation_provider.dart';
import 'providers/donation_cart_provider.dart';
import 'providers/business_provider.dart';
import 'providers/business_catalog_provider.dart';
import 'providers/order_provider.dart';
import 'providers/business_order_provider.dart';
import 'providers/customer_order_provider.dart';
import 'providers/customer_location_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String? _lastUserId;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..loadUserSession()),
        ChangeNotifierProvider(create: (_) => RegistrationProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => SurplusItemProvider()),
        ChangeNotifierProvider(create: (_) => DonationProvider()),
        ChangeNotifierProvider(create: (_) => DonationCartProvider()),
        ChangeNotifierProvider(create: (_) => BusinessProvider()),
        ChangeNotifierProvider(create: (_) => BusinessCatalogProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => BusinessOrderProvider()),
        ChangeNotifierProvider(create: (_) => CustomerOrderProvider()),
        ChangeNotifierProvider(create: (_) => CustomerLocationProvider()),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          // Detect user changes and cancel all streams
          final currentUserId = authProvider.currentUser?.id;
          if (currentUserId != _lastUserId) {
            debugPrint('[MyApp] User changed from $_lastUserId to $currentUserId - cancelling all streams');
            _lastUserId = currentUserId;
            
            // Cancel all provider streams when user changes
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                context.read<CartProvider>().clearCart();
                context.read<DonationProvider>().cancelAllStreams();
                context.read<DonationCartProvider>().clearCart();
                context.read<BusinessOrderProvider>().cancelAllStreams();
                context.read<CustomerOrderProvider>().cancelAllStreams();
                context.read<SurplusItemProvider>().cancelAllStreams();
                context.read<BusinessProvider>().cancelListingsStream();
                context.read<BusinessCatalogProvider>().cancelStream();
              }
            });
          }

          return MaterialApp.router(
            title: 'Wasteless',
            theme: AppTheme.theme,
            routerConfig: appRouter,
            builder: (context, child) {
              return GestureDetector(
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                behavior: HitTestBehavior.translucent,
                child: child,
              );
            },
          );
        },
      ),
    );
  }
}
