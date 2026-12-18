import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:threadly/blocs/auth/auth_cubit.dart';
import 'package:threadly/blocs/cart/cart_bloc.dart';
import 'package:threadly/bloc_shop/bloc_cart_screen.dart';
import 'package:threadly/bloc_shop/bloc_catalog_screen.dart';
import 'package:threadly/bloc_shop/login_screen.dart';
import 'package:threadly/cloud/models/product.dart' as cloud;
import 'package:threadly/cloud/screens/product_detail_screen.dart' as cloud_detail;
import 'package:threadly/cloud/screens/product_explorer_screen.dart';
import 'package:threadly/services/product_api.dart';
import 'package:threadly/data/product_photos.dart';
import 'package:threadly/data/products_data.dart';
import 'package:threadly/main.dart';
import 'package:threadly/models/diary_entry.dart';
import 'package:threadly/utils/image_compress.dart';
import 'package:threadly/models/note_item.dart';
import 'package:threadly/screens/photo_diary_screen.dart';
import 'package:threadly/services/device_gateways.dart';
import 'package:threadly/models/product.dart';
import 'package:threadly/providers/settings_provider.dart';
import 'package:threadly/screens/vault_screen.dart';
import 'package:threadly/storage/local_store.dart';
import 'package:threadly/cloud/screens/deep_link_screen.dart';
import 'package:threadly/providers/cart_provider.dart';
import 'package:threadly/providers/favorites_provider.dart';
import 'package:threadly/utils/deep_link.dart';
import 'package:threadly/screens/catalog_screen.dart';
import 'package:threadly/screens/quick_shop_screen.dart';
import 'package:threadly/utils/style_scorer.dart';
import 'package:threadly/widgets/mannequin.dart';
import 'package:threadly/widgets/product_image.dart';

Product _p(String id) => kProducts.firstWhere((p) => p.id == id);

/// Providers for BLoC + the Provider facade (what main.dart builds).
Widget _blocApp(Widget home,
        {Duration delay = const Duration(milliseconds: 300)}) =>
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CartBloc()),
        BlocProvider(create: (_) => AuthCubit(delay: delay)),
      ],
      child: ChangeNotifierProvider(
        create: (context) => CartProvider(context.read<CartBloc>()),
        child: MaterialApp(home: home),
      ),
    );

Widget _withCart(Widget child) => _blocApp(child);

// ---------- LW10 helpers ----------
final _sample = [
  {
    'id': 1,
    'title': 'Fjallraven Backpack',
    'price': 109, // int on purpose: tests numeric safety
    'description': 'Your perfect pack for everyday use.',
    'category': "men's clothing",
    'image': '',
    'rating': {'rate': 4, 'count': 120},
  },
  {
    'id': 2,
    'title': 'Slim Fit T-Shirt',
    'price': 22.3,
    'description': 'Slim-fitting style.',
    'category': "women's clothing",
    'image': '',
    'rating': {'rate': 3.9, 'count': 70},
  },
  {
    'id': 3,
    'title': 'Gold Plated Ring',
    'price': 168.0,
    'description': 'Classic ring.',
    'category': 'jewelery',
    'image': '',
    'rating': {'rate': 4.6, 'count': 400},
  },
];

http.Response _ok() => http.Response(
      jsonEncode(_sample),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ProductApi _apiReturning(http.Response Function() make) =>
    ProductApi(client: MockClient((_) async => make()));


// ---------- LW11 helpers ----------
Future<LocalStore> _store([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return LocalStore(await SharedPreferences.getInstance());
}

Widget _providers(LocalStore store, Widget child) => MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => CartBloc()),
        BlocProvider(create: (_) => AuthCubit(delay: Duration.zero)),
      ],
      child: MultiProvider(
        providers: [
          Provider<LocalStore>.value(value: store),
          ChangeNotifierProvider(create: (_) => SettingsProvider(store)),
          ChangeNotifierProvider(create: (_) => FavoritesProvider(store)),
          ChangeNotifierProvider(
              create: (context) => CartProvider(context.read<CartBloc>())),
        ],
        child: child,
      ),
    );

Future<Widget> _fullApp([Map<String, Object> values = const {}]) async =>
    _providers(await _store(values), const ThreadlyApp());


// ---------- LW13 fakes (no real camera / GPS in tests) ----------
class _FakeMedia implements MediaGateway {
  PhotoResult result;
  int settingsOpened = 0;
  _FakeMedia(this.result);

  @override
  Future<PhotoResult> pick(PhotoSource source) async => result;
  @override
  Future<String> persistPhoto(String path) async => path;
  @override
  Future<void> openAppSettings() async => settingsOpened++;
}

class _FakeLocation implements LocationGateway {
  LocationResult result;
  int gpsSettingsOpened = 0;
  int appSettingsOpened = 0;
  _FakeLocation(this.result);

  @override
  Future<LocationResult> getCurrentLocation() async => result;
  @override
  Future<void> openLocationSettings() async => gpsSettingsOpened++;
  @override
  Future<void> openAppSettings() async => appSettingsOpened++;
}

const _campusFix = GeoFix(
    latitude: 43.238949, longitude: 76.889709, accuracy: 12.4, altitude: 640);

void main() {
  testWidgets('Root screen shows feed and bottom navigation', (tester) async {
    await tester.pumpWidget(await _fullApp());
    expect(find.text('THREADLY'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text('Favorites (0)'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Guest User'), findsOneWidget);
  });






  // ================= FINAL EXAM: persistence, search, deep link, layout =================
  test('FINAL cart: saved on every change and restored after a restart',
      () async {
    var store = await _store();
    final bloc = CartBloc(
      initial: store.loadCart(),
      onChanged: (s) => store.saveCart(s.items),
    );
    bloc.add(AddProductEvent(_p('t1')));
    bloc.add(AddProductEvent(_p('b1'), size: '32', quantity: 2));
    await pumpEventQueue();
    await bloc.close();

    // "kill the app and open it again": a new store and a new bloc from disk
    store = LocalStore(await SharedPreferences.getInstance());
    final restored = CartBloc(initial: store.loadCart());
    expect(restored.state.count, 3);
    expect(restored.state.items.length, 2);
    expect(restored.state.items[1].size, '32');
    expect(restored.state.totalPrice,
        closeTo(_p('t1').price + 2 * _p('b1').price, 0.001));
    await restored.close();
  });

  test('FINAL cart: broken data on disk never crashes the app', () async {
    final a = await _store({LocalStore.keyCart: '[{"nope":1},"x"]'});
    expect(a.loadCart(), isEmpty);
    final b = await _store({LocalStore.keyCart: 'not json at all'});
    expect(b.loadCart(), isEmpty);
  });

  test('FINAL favorites: bookmarks survive a restart', () async {
    var store = await _store();
    final favorites = FavoritesProvider(store);
    favorites.toggleFavorite('t1');
    favorites.toggleFavorite('b1');
    favorites.toggleFavorite('b1'); // toggled off again
    await pumpEventQueue();

    store = LocalStore(await SharedPreferences.getInstance());
    final restored = FavoritesProvider(store);
    expect(restored.isFavorite('t1'), isTrue);
    expect(restored.isFavorite('b1'), isFalse);
    expect(restored.favoritesCount, 1);
  });

  test('FINAL Product JSON: every catalog item survives a round trip', () {
    for (final p in kProducts) {
      final back = Product.fromJson(p.toJson());
      expect(back.id, p.id);
      expect(back.name, p.name);
      expect(back.price, p.price);
      expect(back.category, p.category);
      expect(back.garment, p.garment);
      expect(back.sizes, p.sizes);
      expect(back.tags, p.tags);
      expect(back.color, p.color);
    }
  });

  test('FINAL deep link: product ids are parsed from links and routes', () {
    expect(parseProductDeepLink('narxoz://store/product/12'), 12);
    expect(parseProductDeepLink('/product/5'), 5);
    expect(parseProductDeepLink('/store/product/7?ref=tg'), 7);
    expect(parseProductDeepLink('/product'), isNull);
    expect(parseProductDeepLink('/detail'), isNull);
    expect(parseProductDeepLink('narxoz://store/product/abc'), isNull);
    expect(parseProductDeepLink(null), isNull);
  });

  test('FINAL API: fetchProduct returns one product, empty body = not found',
      () async {
    final ok = ProductApi(
      client: MockClient((_) async => http.Response(
            jsonEncode(_sample.first),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          )),
    );
    expect((await ok.fetchProduct(1)).title, 'Fjallraven Backpack');

    final empty = ProductApi(client: MockClient((_) async => http.Response('', 200)));
    await expectLater(
      empty.fetchProduct(99),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
    );
  });

  testWidgets('FINAL deep link screen: loading, then the product page',
      (tester) async {
    final api = ProductApi(
      client: MockClient((_) async => http.Response(
            jsonEncode(_sample.first),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          )),
    );
    await tester
        .pumpWidget(_withCart(DeepLinkScreen(productId: 1, api: api)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Fjallraven Backpack'), findsWidgets);
    expect(find.text('Add to Cart'), findsOneWidget);
  });

  testWidgets('FINAL search: the grid is filtered after the debounce pause',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(await _fullApp());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('feed-search')), 'cargo');
    await tester.pump(const Duration(milliseconds: 500)); // debounce fires
    await tester.pump();
    expect(find.text('Olive Cargo Pants'), findsOneWidget);
    expect(find.text('Charcoal Cargo Pants'), findsOneWidget);
    expect(find.text('Slim Denim Jeans'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('feed-search')), 'zzzz');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.textContaining('No results'), findsOneWidget);
  });

  testWidgets('FINAL layout: no RenderFlex overflow on small and large screens',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const sizes = [
      Size(320, 568), // small phone
      Size(360, 740), // normal phone
      Size(768, 1024), // tablet
      Size(1280, 800), // desktop / browser
    ];
    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(await _fullApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Feed at $size');
      for (final tab in ['Catalog', 'Favorites', 'Profile', 'Feed']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$tab at $size');
      }
    }
  });

  // ---------------- LW13: camera, gallery, GPS ----------------
  test('LW13 formatting: coordinates (N/S, E/W) and timestamp', () {
    expect(formatCoords(43.238949, 76.889709), '43.2389° N, 76.8897° E');
    expect(formatCoords(-33.8688, -70.5), '33.8688° S, 70.5000° W');
    expect(formatTimestamp(DateTime(2026, 11, 24, 14, 30, 15)),
        '2026-11-24 14:30:15');
  });

  test('LW13 DiaryEntry: JSON round trip, with and without GPS', () {
    final full = DiaryEntry(
      id: '1',
      photoPath: '/data/diary_1.jpg',
      timestamp: DateTime(2026, 11, 24, 14, 30, 15),
      latitude: 43.238949,
      longitude: 76.889709,
      accuracy: 12.4,
      caption: 'Campus Quad',
    );
    final back = DiaryEntry.fromJson(full.toJson());
    expect(back.caption, 'Campus Quad');
    expect(back.latitude, 43.238949);
    expect(back.accuracy, 12.4);
    expect(back.timestamp, DateTime(2026, 11, 24, 14, 30, 15));
    expect(back.coordsText, '43.2389° N, 76.8897° E');

    final noGps = DiaryEntry.fromJson({'id': '2', 'caption': 'x'});
    expect(noGps.hasLocation, isFalse);
    expect(noGps.coordsText, 'No GPS data');
  });


  test('LW13 web: wide photos are resized to 1080 px and saved as JPEG', () {
    final big = img.Image(width: 2000, height: 1000);
    final png = Uint8List.fromList(img.encodePng(big));
    final out = compressToJpeg(png);
    expect(img.decodeImage(out)!.width, 1080);
    expect(compressToJpeg(Uint8List.fromList([1, 2, 3])).length, 3); // not an image
  });

  test('LW13 web: DiaryEntry keeps the photo bytes inside the JSON', () {
    final entry = DiaryEntry(
      id: '1',
      photoPath: '',
      photoBytes: Uint8List.fromList([1, 2, 3, 4]),
      timestamp: DateTime(2026, 1, 1),
      caption: 'Browser photo',
    );
    final back = DiaryEntry.fromJson(entry.toJson());
    expect(back.photoBytes, [1, 2, 3, 4]);
  });

  test('LW13 LocalStore: diary survives a restart', () async {
    var store = await _store();
    expect(store.loadDiary(), isEmpty);
    await store.saveDiary([
      DiaryEntry(
          id: '1',
          photoPath: 'a.jpg',
          timestamp: DateTime(2026, 1, 1),
          caption: 'First'),
    ]);
    store = LocalStore(await SharedPreferences.getInstance());
    expect(store.loadDiary().single.caption, 'First');
  });

  testWidgets('LW13 diary: camera photo -> automatic GPS -> save entry',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = await _store();
    await tester.pumpWidget(_providers(
      store,
      MaterialApp(
        home: PhotoDiaryScreen(
          media: _FakeMedia(const PhotoResult.photo('/fake/photo.jpg')),
          location: _FakeLocation(const LocationResult.success(_campusFix)),
        ),
      ),
    ));
    expect(find.text('No photo yet'), findsOneWidget); // placeholder

    await tester.tap(find.text('Take Photo'));
    await tester.pumpAndSettle();
    expect(find.text('No photo yet'), findsNothing);
    expect(find.text('43.238949'), findsOneWidget); // fetched automatically
    expect(find.text('76.889709'), findsOneWidget);
    expect(find.text('± 12.4 m'), findsOneWidget);

    await tester.enterText(
        find.byKey(const ValueKey('caption-field')), 'Campus Quad');
    await tester.tap(find.byKey(const ValueKey('save-entry')));
    await tester.pumpAndSettle();

    expect(find.text('Campus Quad'), findsOneWidget);
    expect(find.textContaining('43.2389° N, 76.8897° E'), findsOneWidget);
    final saved = store.loadDiary();
    expect(saved.length, 1);
    expect(saved.first.caption, 'Campus Quad');
    expect(saved.first.latitude, 43.238949);
  });

  testWidgets('LW13 diary: GPS switched off -> dialog opens GPS settings',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final location = _FakeLocation(
        const LocationResult.failure(LocationIssue.serviceDisabled));
    await tester.pumpWidget(_providers(
      await _store(),
      MaterialApp(
        home: PhotoDiaryScreen(
          media: _FakeMedia(const PhotoResult.cancelled()),
          location: location,
        ),
      ),
    ));

    await tester.tap(find.text('Fetch Current GPS Location'));
    await tester.pumpAndSettle();
    expect(find.text('Turn on GPS'), findsOneWidget);

    await tester.tap(find.text('Open GPS settings'));
    await tester.pumpAndSettle();
    expect(location.gpsSettingsOpened, 1);
  });

  testWidgets('LW13 diary: permission denied does not crash',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_providers(
      await _store(),
      MaterialApp(
        home: PhotoDiaryScreen(
          media: _FakeMedia(const PhotoResult.cancelled()),
          location: _FakeLocation(
              const LocationResult.failure(LocationIssue.denied)),
        ),
      ),
    ));
    await tester.tap(find.text('Fetch Current GPS Location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Location permission denied'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LW13 diary: camera "Don\'t ask again" -> settings dialog',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final media = _FakeMedia(
        const PhotoResult.failure(PhotoIssue.cameraDeniedForever));
    await tester.pumpWidget(_providers(
      await _store(),
      MaterialApp(
        home: PhotoDiaryScreen(
          media: media,
          location: _FakeLocation(const LocationResult.success(_campusFix)),
        ),
      ),
    ));
    await tester.tap(find.text('Take Photo'));
    await tester.pumpAndSettle();
    expect(find.text('Camera is blocked'), findsOneWidget);

    await tester.tap(find.text('Open app settings'));
    await tester.pumpAndSettle();
    expect(media.settingsOpened, 1);
  });

  testWidgets('LW13 diary: saving without a photo asks for one',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = await _store();
    await tester.pumpWidget(_providers(
      store,
      MaterialApp(
        home: PhotoDiaryScreen(
          media: _FakeMedia(const PhotoResult.cancelled()),
          location: _FakeLocation(const LocationResult.success(_campusFix)),
        ),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('save-entry')));
    await tester.pumpAndSettle();
    expect(find.text('Take or pick a photo first'), findsOneWidget);
    expect(store.loadDiary(), isEmpty);
  });

  // ---------------- LW12: BLoC / Cubit ----------------
  test('LW12 AuthCubit: Loading -> Success for the demo account', () async {
    final cubit = AuthCubit(delay: Duration.zero);
    final check = expectLater(
      cubit.stream,
      emitsInOrder([
        const AuthLoading(),
        const AuthSuccess('Student', 'student@narxoz.kz'),
      ]),
    );
    await cubit.login('student@narxoz.kz', '123456');
    await check;
    await cubit.close();
  });

  test('LW12 AuthCubit: wrong password -> Loading -> Error', () async {
    final cubit = AuthCubit(delay: Duration.zero);
    final check = expectLater(
      cubit.stream,
      emitsInOrder([const AuthLoading(), const AuthError('Invalid email or password')]),
    );
    await cubit.login('student@narxoz.kz', 'oops');
    await check;
    await cubit.close();
  });

  test('LW12 Equatable: states are compared by value', () {
    expect(const AuthError('x'), const AuthError('x'));
    expect(const AuthSuccess('a', 'b'), isNot(const AuthSuccess('a', 'c')));
    expect(const AuthInitial(), const AuthInitial());
  });

  test('LW12 CartBloc: add, remove and clear events', () async {
    final bloc = CartBloc();
    final hoodie = _p('t1');
    final jeans = _p('b1');

    bloc.add(AddProductEvent(hoodie));
    bloc.add(AddProductEvent(jeans));
    bloc.add(AddProductEvent(hoodie));
    await pumpEventQueue();
    expect(bloc.state.count, 3);
    expect(bloc.state.items.length, 2);
    expect(bloc.state.totalPrice, closeTo(2 * hoodie.price + jeans.price, 0.001));

    bloc.add(RemoveProductEvent(hoodie.id));
    await pumpEventQueue();
    expect(bloc.state.count, 1);

    bloc.add(const ClearCartEvent());
    await pumpEventQueue();
    expect(bloc.state.items, isEmpty);
    await bloc.close();
  });

  test('LW12 CartBloc: an equal state is not emitted twice', () async {
    final bloc = CartBloc();
    final emitted = <CartState>[];
    final sub = bloc.stream.listen(emitted.add);

    bloc.add(const ClearCartEvent()); // cart already empty -> same state
    await pumpEventQueue();
    expect(emitted, isEmpty);

    bloc.add(AddProductEvent(_p('t1')));
    await pumpEventQueue();
    expect(emitted.length, 1);

    await sub.cancel();
    await bloc.close();
  });

  testWidgets('LW12 login: spinner, red SnackBar on error, navigation on success',
      (tester) async {
    await tester.pumpWidget(_blocApp(const LoginScreen()));

    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'student@narxoz.kz');
    await tester.enterText(
        find.byKey(const ValueKey('login-password')), 'wrong');
    await tester.tap(find.byKey(const ValueKey('login-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // builder: button replaced by the spinner while AuthLoading
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const ValueKey('login-button')), findsNothing);

    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    // listener: SnackBar for AuthError
    expect(find.text('Invalid email or password'), findsOneWidget);
    expect(find.byKey(const ValueKey('login-button')), findsOneWidget);

    await tester.enterText(
        find.byKey(const ValueKey('login-password')), '123456');
    await tester.tap(find.byKey(const ValueKey('login-button')));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    // listener: navigation on AuthSuccess
    expect(find.byType(BlocCatalogScreen), findsOneWidget);
    expect(find.text('Welcome, Student!'), findsOneWidget);
  });

  testWidgets('LW12 catalog badge and cart screen stay in sync (BlocBuilder)',
      (tester) async {
    await tester.pumpWidget(_blocApp(const BlocCatalogScreen()));

    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget); // badge

    // the Provider facade sees the very same cart
    final facade = Provider.of<CartProvider>(
        tester.element(find.byType(BlocCatalogScreen)),
        listen: false);
    expect(facade.count, 1);

    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.shopping_cart));
    await tester.pumpAndSettle();
    expect(find.byType(BlocCartScreen), findsOneWidget);
    expect(find.text('Cart (2)'), findsOneWidget);

    // remove the line -> empty cart + BlocListener SnackBar
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Cart is empty now'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNothing); // badge is gone
  });

  testWidgets('LW12 cart screen: Clear All removes everything', (tester) async {
    await tester.pumpWidget(_blocApp(const BlocCatalogScreen()));
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.shopping_cart));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
  });

  // ---------------- LW11: local storage ----------------
  test('LW11 NoteItem: toJson / fromJson round trip and safe defaults', () {
    const note = NoteItem(
      id: '1',
      title: 'Buy sneakers',
      dateText: '01.01.2026  10:00',
      isCompleted: true,
    );
    final back = NoteItem.fromJson(note.toJson());
    expect(back.id, '1');
    expect(back.title, 'Buy sneakers');
    expect(back.isCompleted, isTrue);

    final broken = NoteItem.fromJson({'id': 5});
    expect(broken.id, '5');
    expect(broken.title, '');
    expect(broken.isCompleted, isFalse);
  });

  test('LW11 LocalStore: defaults, then values survive a "restart"', () async {
    var store = await _store();
    expect(store.isDarkMode, isFalse); // ?? false
    expect(store.displayName, 'Guest User'); // ?? 'Guest User'
    expect(store.loadNotes(), isEmpty);

    await store.setDarkMode(true);
    await store.setDisplayName('  Aigerim ');
    await store.saveNotes(const [
      NoteItem(id: 'b', title: 'Second', dateText: 'd2', isCompleted: true),
      NoteItem(id: 'a', title: 'First', dateText: 'd1'),
    ]);

    // new LocalStore object reading the same disk data = cold restart
    store = LocalStore(await SharedPreferences.getInstance());
    expect(store.isDarkMode, isTrue);
    expect(store.displayName, 'Aigerim'); // trimmed
    final notes = store.loadNotes();
    expect(notes.map((n) => n.title), ['Second', 'First']); // order kept
    expect(notes.first.isCompleted, isTrue);
    expect(store.rawNotesJson, contains('"title":"Second"'));
  });

  test('LW11 LocalStore: corrupted JSON never crashes the app', () async {
    final store = await _store({LocalStore.keyNotes: 'this is {not json'});
    expect(store.loadNotes(), isEmpty);
  });

  testWidgets('LW11 theme: saved dark mode is used on the very first frame',
      (tester) async {
    await tester.pumpWidget(await _fullApp({LocalStore.keyDarkMode: true}));
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('LW11 vault: name, theme switch and notes CRUD are saved',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = await _store();
    await tester.pumpWidget(
        _providers(store, const MaterialApp(home: VaultScreen())));
    expect(find.text('Hello, Guest User'), findsOneWidget);

    // username
    await tester.enterText(find.byKey(const ValueKey('name-field')), 'Aigerim');
    await tester.tap(find.byKey(const ValueKey('save-name')));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Aigerim'), findsOneWidget);
    expect(store.displayName, 'Aigerim');

    // dark mode switch
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(store.isDarkMode, isTrue);

    // add 2 notes (newest first)
    for (final t in ['Buy white sneakers', 'Pick up jacket']) {
      await tester.enterText(find.byKey(const ValueKey('note-field')), t);
      await tester.tap(find.byKey(const ValueKey('add-note')));
      await tester.pumpAndSettle();
    }
    expect(store.loadNotes().map((n) => n.title),
        ['Pick up jacket', 'Buy white sneakers']);

    // toggle the first one
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(store.loadNotes().first.isCompleted, isTrue);

    // delete it
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(store.loadNotes().length, 1);
    expect(store.loadNotes().first.title, 'Buy white sneakers');
  });

  testWidgets('LW11 vault: a fresh start restores saved notes and name',
      (tester) async {
    final store = await _store({
      LocalStore.keyUserName: 'Aigerim',
      LocalStore.keyNotes:
          '[{"id":"1","title":"Saved before restart","dateText":"d","isCompleted":true}]',
    });
    await tester.pumpWidget(
        _providers(store, const MaterialApp(home: VaultScreen())));
    expect(find.text('Hello, Aigerim'), findsOneWidget);
    expect(find.text('Saved before restart'), findsOneWidget);
  });

  // ---------------- LW10: REST API ----------------
  test('LW10 fromJson: int price/rating are safe, missing fields have fallbacks',
      () {
    final p = cloud.Product.fromJson(_sample.first);
    expect(p.price, 109.0);
    expect(p.rating, 4.0);
    expect(p.reviewCount, 120);
    expect(p.deepLink, 'narxoz://store/product/1');

    final empty = cloud.Product.fromJson({'id': 7});
    expect(empty.title, 'No title');
    expect(empty.price, 0.0);
    expect(empty.rating, 0.0);
    expect(empty.imageUrl, '');
  });

  test('LW10 API: 200 parses the list', () async {
    final list = await _apiReturning(_ok).fetchProducts();
    expect(list.length, 3);
    expect(list[1].title, 'Slim Fit T-Shirt');
  });

  test('LW10 API: 404 and 500 become friendly ApiExceptions', () async {
    await expectLater(
      _apiReturning(() => http.Response('nope', 404)).fetchProducts(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
    );
    await expectLater(
      _apiReturning(() => http.Response('boom', 500)).fetchProducts(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 500)),
    );
  });

  test('LW10 API: offline becomes ApiException without status code', () async {
    final api = ProductApi(
        client: MockClient((_) async => throw http.ClientException('offline')));
    await expectLater(
      api.fetchProducts(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', null)),
    );
  });

  testWidgets('LW10 explorer: loading -> success list', (tester) async {
    await tester.pumpWidget(
        _withCart(ProductExplorerScreen(api: _apiReturning(_ok))));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Fjallraven Backpack'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('LW10 explorer: offline error screen and working Retry',
      (tester) async {
    var calls = 0;
    final api = ProductApi(
      client: MockClient((_) async {
        calls++;
        if (calls == 1) throw http.ClientException('offline');
        return _ok();
      }),
    );
    await tester.pumpWidget(_withCart(ProductExplorerScreen(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.text('Retry Connection'), findsOneWidget);

    await tester.tap(find.text('Retry Connection'));
    await tester.pumpAndSettle();
    expect(find.text('Fjallraven Backpack'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('LW10 detail: carousel counter and share sheet', (tester) async {
    final p = cloud.Product.fromJson(_sample.first);
    await tester.pumpWidget(_withCart(cloud_detail.ProductDetailScreen(product: p)));
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.share));
    await tester.pumpAndSettle();
    expect(find.text('narxoz://store/product/1'), findsOneWidget);
    expect(find.byIcon(Icons.copy), findsWidgets);
  });

  testWidgets('LW10 detail: Add to Cart goes into the global cart',
      (tester) async {
    final bloc = CartBloc();
    final p = cloud.Product.fromJson(_sample.first);
    await tester.pumpWidget(BlocProvider.value(
      value: bloc,
      child: ChangeNotifierProvider(
        create: (_) => CartProvider(bloc),
        child: MaterialApp(
            home: cloud_detail.ProductDetailScreen(product: p)),
      ),
    ));
    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();
    expect(bloc.state.count, 1);
    expect(bloc.state.items.first.product.name, 'Fjallraven Backpack');
  });

  // ---------------- LW9: Provider ----------------
  test('CartProvider (facade over CartBloc): toggle, add, total, clear',
      () async {
    final bloc = CartBloc();
    final cart = CartProvider(bloc);
    var notified = 0;
    cart.addListener(() => notified++);

    final hoodie = _p('t1');
    final jeans = _p('b1');

    cart.toggleItem(hoodie);
    await pumpEventQueue(); // BLoC handles events asynchronously
    expect(cart.contains(hoodie), isTrue);
    expect(cart.count, 1);

    cart.addItem(jeans, qty: 2);
    await pumpEventQueue();
    expect(cart.count, 3);
    expect(cart.totalPrice, closeTo(hoodie.price + 2 * jeans.price, 0.001));

    cart.toggleItem(hoodie); // toggle again = remove
    await pumpEventQueue();
    expect(cart.contains(hoodie), isFalse);

    cart.clear();
    await pumpEventQueue();
    expect(cart.isEmpty, isTrue);
    expect(notified, 4);

    cart.dispose();
    await bloc.close();
  });

  testWidgets('LW9: Quick Shop and Cart screens stay in sync',
      (tester) async {
    await tester.pumpWidget(_withCart(const QuickShopScreen()));
    expect(find.text('Add to Cart'), findsWidgets);
    expect(find.text('Remove'), findsNothing);

    // add on screen 1 -> button flips and badge shows 1
    await tester.tap(find.text('Add to Cart').first);
    await tester.pumpAndSettle();
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // open screen 2: item is there
    await tester.tap(find.byIcon(Icons.shopping_cart));
    await tester.pumpAndSettle();
    expect(find.text('My cart (1)'), findsOneWidget);

    // remove on screen 2 -> cart is empty
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);

    // back on screen 1: button is "Add to Cart" again, no badge
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Remove'), findsNothing);
    expect(find.text('Add to Cart'), findsWidgets);
  });

  // ---------------- LW8 ----------------
  testWidgets('catalog: toggle list/grid, swipe to delete and UNDO',
      (tester) async {
    await tester.pumpWidget(_providers(
        await _store(), const MaterialApp(home: CatalogScreen())));
    expect(find.byType(ListView), findsOneWidget);
    expect(find.text('Smart Catalog (${kProducts.length})'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);

    await tester.tap(find.byIcon(Icons.view_list));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Dismissible).first, const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(find.text('Smart Catalog (${kProducts.length - 1})'), findsOneWidget);
    expect(find.text('UNDO'), findsOneWidget);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(find.text('Smart Catalog (${kProducts.length})'), findsOneWidget);
    expect(find.text('Oversize Black Hoodie'), findsOneWidget);
  });

  testWidgets('catalog: pull-to-refresh prepends a new item', (tester) async {
    await tester.pumpWidget(_providers(
        await _store(), const MaterialApp(home: CatalogScreen())));
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Smart Catalog (${kProducts.length + 1})'), findsOneWidget);
  });


  test('photo map only points to existing products and uses https links', () {
    final ids = kProducts.map((p) => p.id).toSet();
    for (final e in kProductPhotos.entries) {
      expect(ids.contains(e.key), isTrue, reason: 'unknown product id ${e.key}');
      expect(e.value.startsWith('https://'), isTrue, reason: e.key);
    }
    expect(photoUrlOf(_p('t2')), isNotNull);
    expect(photoUrlOf(_p('b1')), isNull); // no photo yet -> drawing is used
  });

  // ---------------- drawing ----------------
  testWidgets('every garment illustration paints without errors',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Wrap(
          children: [
            for (final p in kProducts)
              SizedBox(width: 60, height: 60, child: ProductImage(product: p)),
          ],
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('mannequin and flat lay render a full outfit', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 200,
              height: 360,
              child: Mannequin(
                top: _p('t1'),
                bottom: _p('b1'),
                shoes: _p('s2'),
                accessory: _p('a2'),
              ),
            ),
            SizedBox(
              width: 200,
              height: 360,
              child: OutfitFlatLay(
                top: _p('t2'),
                bottom: _p('b2'),
                shoes: _p('s1'),
                accessory: _p('a1'),
              ),
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('empty outfit scores zero', () {
    final r = StyleScorer.evaluate({for (final c in ProductCategory.values) c: null});
    expect(r.score, 0);
  });

  test('neutral outfit scores higher than clashing outfit', () {
    final neutral = StyleScorer.evaluate({
      ProductCategory.top: _p('t1'),
      ProductCategory.bottom: _p('b2'),
      ProductCategory.shoes: _p('s1'),
      ProductCategory.accessory: null,
    });
    final clash = StyleScorer.evaluate({
      ProductCategory.top: _p('t4'),
      ProductCategory.bottom: _p('b3'),
      ProductCategory.shoes: _p('s3'),
      ProductCategory.accessory: null,
    });
    expect(neutral.score, greaterThan(clash.score));
  });
}
