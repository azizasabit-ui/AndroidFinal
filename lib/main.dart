import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'blocs/auth/auth_cubit.dart';
import 'blocs/cart/cart_bloc.dart';
import 'cloud/screens/deep_link_screen.dart';
import 'models/product.dart';
import 'providers/cart_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/product_detail_screen.dart';
import 'screens/root_screen.dart';
import 'storage/local_store.dart';
import 'utils/deep_link.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final store = LocalStore(prefs);

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => CartBloc(
            initial: store.loadCart(),
            onChanged: (state) => store.saveCart(state.items),
          ),
        ),
        BlocProvider(create: (_) => AuthCubit()),
      ],
      child: MultiProvider(
        providers: [
          Provider<LocalStore>.value(value: store),
          ChangeNotifierProvider(create: (_) => SettingsProvider(store)),
          ChangeNotifierProvider(create: (_) => FavoritesProvider(store)),
          ChangeNotifierProvider(
              create: (context) => CartProvider(context.read<CartBloc>())),
        ],
        child: const ThreadlyApp(),
      ),
    ),
  );
}

ThemeData _buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF6C5CE7),
    brightness: brightness,
  );
  final background = brightness == Brightness.light
      ? const Color(0xFFF7F7FB)
      : const Color(0xFF121218);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}

class ThreadlyApp extends StatelessWidget {
  const ThreadlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: the whole app re-themes when the switch is toggled
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      title: 'THREADLY',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      home: const RootScreen(),
      onGenerateRoute: (routeSettings) {
        final name = routeSettings.name;

        if (name == '/detail' && routeSettings.arguments is Product) {
          final product = routeSettings.arguments as Product;
          return MaterialPageRoute(
            settings: routeSettings,
            builder: (_) => ProductDetailScreen(product: product),
          );
        }

        final productId = parseProductDeepLink(name);
        if (productId != null) {
          return MaterialPageRoute(
            settings: routeSettings,
            builder: (_) => DeepLinkScreen(productId: productId),
          );
        }
        return null;
      },
    );
  }
}
