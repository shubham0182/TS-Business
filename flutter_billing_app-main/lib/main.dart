import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'config/routes/app_routes.dart';
import 'core/data/hive_database.dart';
import 'core/service_locator.dart' as di;
import 'core/bloc/connectivity_cubit.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/billing/presentation/bloc/billing_bloc.dart';
import 'features/product/presentation/bloc/product_bloc.dart';
import 'features/shop/presentation/bloc/shop_bloc.dart';
import 'features/settings/presentation/bloc/printer_bloc.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await HiveDatabase.init();
  await di.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (context) => ThemeCubit()),
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc()..add(CheckAuthEvent()),
        ),
        BlocProvider<ProductBloc>(
            create: (context) => di.sl<ProductBloc>()),
        BlocProvider<ShopBloc>(
            create: (context) => di.sl<ShopBloc>()),
        BlocProvider<BillingBloc>(
            create: (context) =>
                BillingBloc(getProductByBarcodeUseCase: di.sl())),
        BlocProvider<PrinterBloc>(
            create: (context) => di.sl<PrinterBloc>()),
        BlocProvider<ConnectivityCubit>(
            create: (context) => di.sl<ConnectivityCubit>()),
      ],
      child: BlocConsumer<ConnectivityCubit, ConnectivityState>(
        listenWhen: (previous, current) =>
            previous.isOffline != current.isOffline,
        listener: (context, state) {
          if (state.isOffline) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.cloud_off, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text('You are offline. Changes will sync when connected.'),
                  ],
                ),
                backgroundColor: Colors.orange.shade800,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 4),
              ),
            );
          } else if (state.pendingSync > 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.sync, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text('Back online — syncing changes...'),
                  ],
                ),
                backgroundColor: Colors.teal,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        },
        builder: (context, connectivityState) {
          return BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return _ThemeLoader(
                child: MaterialApp.router(
                  title: 'TS Business',
                  theme: context.read<ThemeCubit>().isWhiteTheme
                      ? AppTheme.whiteTheme
                      : AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: themeMode,
                  routerConfig: router,
                  debugShowCheckedModeBanner: false,
                ),
              );
            },
          );
        },
      ),
      );
  }
}

class _ThemeLoader extends StatefulWidget {
  final Widget child;
  const _ThemeLoader({required this.child});

  @override
  State<_ThemeLoader> createState() => _ThemeLoaderState();
}

class _ThemeLoaderState extends State<_ThemeLoader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ThemeCubit>().loadFromFirestore();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
