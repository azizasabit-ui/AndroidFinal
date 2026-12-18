# THREADLY - Clothing Store with Virtual Try-On
**Final Capstone Project** - Cross-Platform Mobile Application Development (Flutter & Dart), Narxoz University.

> **Problem:** buying clothes online is guesswork: you buy single items and hope they match.
> **User:** students and young people who want to see an outfit *before* they buy it.
> **Solution:** a store with a live **Outfit Builder** (style score from color theory), a cloud catalog,
> one shared cart and offline-first storage.

## Screenshots
| Feed | Product page | Outfit Builder |
|---|---|---|
| ![Feed](docs/screenshots/01_feed.png) | ![Product](docs/screenshots/02_product.png) | ![Builder](docs/screenshots/03_builder.png) |

| Cart | Cloud (REST) | Dark mode |
|---|---|---|
| ![Cart](docs/screenshots/04_cart.png) | ![Cloud](docs/screenshots/05_cloud.png) | ![Dark](docs/screenshots/06_dark.png) |

_Put the PNG files into `docs/screenshots/` with exactly these names._

## Dependencies (`pubspec.yaml`)
| Package | Purpose |
|---|---|
| `flutter_bloc`, `equatable` | `CartBloc`, `AuthCubit`, immutable states |
| `provider` | `SettingsProvider`, `FavoritesProvider`, `CartProvider` |
| `http` | REST client (`fakestoreapi.com`) |
| `shared_preferences` | theme, cart, favorites, notes, diary on disk |
| `image_picker`, `permission_handler`, `geolocator`, `path_provider` | camera, gallery, GPS, app folder |
| `camera_web`, `camera_platform_interface` | live camera in the browser (web only) |
| `image` | JPEG compression of browser photos |
| `flutter_native_splash`, `flutter_launcher_icons` (dev) | splash screen and app icon |
| `flutter_lints` (dev) | lint rules |

## Features
| Area | What it does |
|---|---|
| Shop | Feed with search (debounce), category chips, favorites, product page with Hero-style detail, cart |
| Outfit Builder | Mannequin / flat-lay try-on, Style Score (0-100), shuffle, saved looks |
| Cloud | Live REST catalog (`fakestoreapi.com`): loading -> list -> error + retry, pull-to-refresh, Hero + photo carousel, share deep link |
| Catalog tab | List/Grid toggle, pull-to-refresh, swipe-to-delete + UNDO, empty state |
| Enterprise shop | Login (Cubit) -> Catalog -> Cart (Bloc) |
| Offline | Theme, name, notes, cart, favorites, photo diary survive a force-quit |
| Hardware | Camera, gallery, GPS photo diary |

## Final exam rubric -> where it is in the code
| # | Criterion | Evidence |
|---|---|---|
| 1 | Architecture (15) | `lib/models`, `lib/providers`, `lib/screens`, `lib/widgets` (+ `bloc`, `cloud`, `storage`, `services`, `utils`, `data`); sound null safety, `const` constructors; 10+ commits via `tool/make_commits.*`; this README |
| 2 | UI/UX (20) | 5-tab `BottomNavigationBar` + `Navigator` (named routes with arguments), 15+ screens; overflow-safe layouts (`Expanded`, `Wrap`, `FittedBox`, max-width constraints) proven by `test/widget_test.dart` "no RenderFlex overflow" at 320x568, 360x740, 768x1024, 1280x800; `Hero`, `PageView.builder` carousel, `RefreshIndicator` |
| 3 | State (20) | `flutter_bloc` (`CartBloc`, `AuthCubit`) + `provider` (`SettingsProvider`, `FavoritesProvider`, `CartProvider` facade); cart badge on Feed / Cloud / Catalog updates live; `context.watch` / `Consumer` in `build`, `context.read` in `onPressed` |
| 4 | Networking (20) | `lib/cloud`: `http.get(...).timeout(10 s)`, `Product.fromJson` with `(json['price'] as num?)?.toDouble() ?? 0.0`, 3 UI states + **Retry Connection** |
| 5 | Local storage (15) | `main()` reads `SharedPreferences` before `runApp()` (theme); cart (`CartBloc.initial/onChanged` + `jsonEncode`), favorites (`setStringList`), notes and diary saved as JSON; kill-and-restart verified by tests |
| 6 | Presentation (10) | pitch above; Q&A cheat-sheets in the appendix |
| + | Bonus | debounce search (Feed), deep link `narxoz://store/product/{id}` (Android manifest + iOS plist + `DeepLinkScreen`), icon + splash (`flutter_native_splash`, `flutter_launcher_icons`) |

## Architecture
```
lib/
  main.dart            providers + themes + routes (deep link)
  models/              Product, NoteItem, DiaryEntry
  data/                catalog, photo links
  providers/           SettingsProvider, FavoritesProvider, CartProvider (facade)
  blocs/               auth (Cubit), cart (Bloc, Equatable states)
  storage/             LocalStore (SharedPreferences + JSON)
  cloud/               REST client, models, screens (Hero, carousel, deep link)
  screens/ widgets/    UI
  services/ utils/     camera/GPS gateways, scorer, image compression, deep-link parser
```
Data flow: `UI -> event/method -> Bloc/Provider -> LocalStore (disk) + notify -> UI`.

## Run
```bash
flutter create .                       # once: creates android/ ios/ folders
dart tool/setup_permissions.dart       # once: permissions + deep link in manifest / plist
dart run flutter_native_splash:create  # once: splash
dart run flutter_launcher_icons        # once: app icon
flutter pub get
flutter run                            # phone or Android emulator
flutter test
```
Browser: `flutter run -d web-server --web-port=8080` and open `http://localhost:8080` (a fixed address keeps saved data).
Deep link demo (Android): `adb shell am start -a android.intent.action.VIEW -d "narxoz://store/product/3"`.

## Kill-and-restart demo
1. Add 2 items to the cart, tap 2 hearts, add 2 notes, switch dark mode, save a name.
2. Force-quit the app (swipe it away) and open it again.
3. Theme, cart + badge, favorites, notes and name are restored.

---
# Appendix: lab-by-lab notes and defense cheat-sheets
(Flutter capstone, Milestone 1)

**Problem:** online clothes shopping is guesswork — you buy single items and
hope they match. **User:** students and young people who want to see an outfit
before they buy it.

## ⭐ Unique feature: Virtual Try-On (Outfit Builder)
- A mannequin **wears the real products**: hoodie, tee, sweater, bomber, jeans,
  chinos, cargo pants, sneakers, boots, runners, watch and backpack. Each item is
  drawn with its own shape and details (pockets, zippers, laces, stitching).
- Pick a top, bottom, shoes and accessory — garments fade in on the body.
- **Style Score (0-100)** from color theory (`lib/utils/style_scorer.dart`) + text tip.
- **Shuffle** 🎲, **Save look** / **My looks**, **Add whole look to cart**.
- "Try it on the mannequin" button on every product page.
- Preview toggle: neutral retail **mannequin** or **flat lay** (garments laid out on a table).

## Catalog
25 products in 4 categories (Tops, Bottoms, Shoes, Accessories) with filters,
favorites, ratings, sizes, quantity and cart.

### Using real photos
Every product accepts an optional `imageUrl` (see `lib/models/product.dart`):
```dart
Product(..., imageUrl: 'https://your-site.com/photos/hoodie.jpg')
```
If the URL is missing or fails to load, the vector illustration is shown.
(For local files, replace `Image.network` with `Image.asset` in `widgets/product_image.dart`.)

## LAB 7 - Navigation & Tabs
- `RootScreen` with **BottomNavigationBar**: Feed / Favorites (badge) / Profile; `IndexedStack` keeps state.
- **Navigator.push with arguments:** `pushNamed('/detail', arguments: product)` → `onGenerateRoute` builds `ProductDetailScreen` with the full `Product`.
- **Navigator.pop:** AppBar back icon + in-body "Back to shopping" button.

## Running in the browser (Chrome) - IMPORTANT
- **Data disappears after closing the site?** `flutter run -d chrome` starts Chrome with a NEW temporary profile on a RANDOM port every time. The browser storage (localStorage, used by SharedPreferences) belongs to one address (host + port), so a new port = a new, empty site. This is not a bug in the code.
  **Fix:** use a fixed address in your normal Chrome:
  ```bash
  flutter run -d web-server --web-port=8080     # then open http://localhost:8080
  ```
  (or double click `run_web.bat`). Everything (theme, name, notes, diary with photos) now survives closing the tab and restarting.
  Alternative: `flutter run -d chrome --web-port=8080 --web-browser-flag="--user-data-dir=C:\flutter_chrome_profile"`.
- **Take Photo opened the gallery?** Browsers cannot open a camera through `image_picker` (it shows a file chooser). On the web the app now opens its own live camera screen (`screens/web_camera_screen.dart`, web-only `camera_web` so Android Gradle is not affected). On phones the native camera is used. Allow the camera in Chrome when asked.
- In the browser photos are stored as compressed JPEG (base64) inside the saved data; on phones they are files.

## LW13 - Multimedia & Hardware (Profile -> Photo Diary)
Camera + gallery + GPS + caption -> geotagged diary saved offline.

**Setup (platform folders are generated, so run this once):**
```bash
flutter create .
dart tool/setup_permissions.dart     # adds permissions to AndroidManifest.xml and Info.plist
flutter pub get
flutter run                          # needs a phone / emulator for camera and GPS
```
The script adds: Android `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `READ_MEDIA_IMAGES` (+ `READ_EXTERNAL_STORAGE` up to API 32); iOS `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription`, and the `PERMISSION_*` flags in `ios/Podfile` (permission_handler needs them on iOS). Manual copies of the lines are in `platform_config/`.

- `services/device_gateways.dart`: `DeviceMediaGateway` (permission_handler for the camera, `ImagePicker.pickImage(imageQuality: 80, maxWidth: 1080)`) and `DeviceLocationGateway` (`isLocationServiceEnabled`, `checkPermission` / `requestPermission`, `getCurrentPosition(desiredAccuracy: LocationAccuracy.high)`, 20 s timeout).
- `screens/photo_diary_screen.dart`: preview box (placeholder icon), latitude / longitude / accuracy / altitude / timestamp, Take Photo / Pick Gallery / Fetch GPS, spinner while the GPS locks, caption + Save, scrollable diary feed (thumbnail, caption, coordinates, time).
- GPS is fetched automatically after a camera photo; denial never crashes: SnackBar, or a dialog with "Open GPS settings" / "Open app settings".
- `widgets/local_photo.dart`: `Image.file(File(path))` on phones (`Image.network` in the browser).
- Diary metadata is saved with SharedPreferences (JSON); the photo is copied to the app documents folder so it survives cache cleaning.
- Camera and GPS need a real device/emulator. In Chrome the gallery and GPS work (browser permission), photos are not kept after reload.

### Defense cheat-sheet (LW13)
- *Why is `NSCameraUsageDescription` mandatory on iOS?* iOS shows its text in the permission pop-up and **terminates the app** the moment it touches the camera without that key; Apple also rejects such apps. The text must honestly explain why the camera is needed.
- *What happens after "Don't ask again" on Android?* The permission becomes permanently denied: `shouldShowRequestPermissionRationale` is false, `request()` returns "denied" at once without any window (geolocator returns `deniedForever`). The only way back is to send the user to the app settings (`openAppSettings()` / `Geolocator.openAppSettings()`).
- *Why check `isLocationServiceEnabled()` first?* The app can have permission while the device GPS switch is off; then no position can be read.
- *Why `imageQuality` and `maxWidth`?* Phone photos are 3-10 MB; compression and resizing save memory, disk and upload time.
- *Why copy the photo to the documents folder?* The picker returns a temporary cache file the OS may delete.
- *Why `Image.file` and not `Image.network`?* The picture is a local file, not a URL.
- *Why ask permission at runtime?* Since Android 6 / iOS the user grants dangerous permissions while using the app, not at install time.

## LW12 - BLoC & Cubit (Profile -> Enterprise Shop (BLoC))
Flow: **Login -> Catalog -> Cart**. Demo account: `student@narxoz.kz` / `123456`.
- `blocs/auth/auth_state.dart`: `AuthInitial`, `AuthLoading`, `AuthSuccess(username, email)`, `AuthError(message)` - immutable, `Equatable` (`props`).
- `blocs/auth/auth_cubit.dart`: `login(email, password)` emits `AuthLoading`, waits 1.5 s (simulated server), then `AuthSuccess` or `AuthError`.
- `bloc_shop/login_screen.dart`: `BlocConsumer<AuthCubit, AuthState>` - **listener**: red floating SnackBar on error, navigation to the catalog on success; **builder**: spinner instead of the button while loading.
- `blocs/cart/`: events `AddProductEvent(product)`, `RemoveProductEvent(productId)`, `ClearCartEvent()` (+ `ChangeQuantityEvent`), state `CartState(items, totalPrice, count)`, `CartBloc` with `on<Event>` handlers.
- `bloc_shop/bloc_catalog_screen.dart`: "Add" dispatches `AddProductEvent`; AppBar badge = `BlocBuilder<CartBloc, CartState>`; per-row "In cart" uses `buildWhen`.
- `bloc_shop/bloc_cart_screen.dart`: items, remove buttons (`RemoveProductEvent`), total, **Clear All** (`ClearCartEvent`); `BlocListener` shows a one-time SnackBar when the cart becomes empty.
- `providers/cart_provider.dart` is now a thin **facade over CartBloc**, so older Provider screens (Quick Shop, product page, Cloud tab) and the BLoC screens share ONE cart.
- BLoC objects are provided above `MaterialApp` in `main.dart` (`MultiBlocProvider`).

### Defense cheat-sheet (LW12)
- *BlocBuilder vs BlocListener vs BlocConsumer?* Builder = draws widgets for every state. Listener = runs a side effect ONCE per state change (SnackBar, navigation, dialog) and returns no UI. Consumer = both in one widget.
- *Why Equatable?* Bloc compares the new state with the old one using `==`. Without Equatable two states with the same data are "different" objects, so the UI rebuilds needlessly (or, with mutable data, not at all). `props` lists the fields that define equality.
- *Why immutable states?* A new object is emitted for every change; the old one is never modified, so changes are detected and history is predictable.
- *Cubit vs Bloc?* Cubit: methods + `emit`. Bloc: events + `on<Event>` handlers; better when you need traceability of "what happened".
- *Why `emit` only a new state?* Bloc ignores a state equal to the previous one.
- *Why is the listener the right place for navigation/SnackBar?* `build()` can run many times; side effects there would repeat on every rebuild.
- *Why is the cart event-driven?* Each action is a named event (add/remove/clear): easy to log, test and extend.
- *`context.read` vs `context.watch`?* Same rule as Provider: `read` in callbacks (`add(event)`), `BlocBuilder`/`watch` for drawing.

## LW11 - Local Data Storage (SharedPreferences, screen "Offline Vault")
Open: **Profile -> Offline Vault**. Dark mode and the username also appear on the Profile tab (same data).
- `main.dart`: `WidgetsFlutterBinding.ensureInitialized()` -> `await SharedPreferences.getInstance()` BEFORE `runApp()` -> the saved theme is known on the first frame (no white flash).
- `storage/local_store.dart`: all disk access. `getBool/setBool` (`'app_theme_dark_mode'`, `?? false`), `getString/setString` (`'user_display_name'`, `?? 'Guest User'`), notes list -> `jsonEncode` -> one String (`'saved_notes_json'`) and back with `jsonDecode`.
- `models/note_item.dart`: `NoteItem(id, title, dateText, isCompleted)` + `toJson()` + `factory fromJson()`.
- `providers/settings_provider.dart`: theme + username state; switches the whole app theme instantly and saves it.
- `screens/vault_screen.dart`: dark-mode switch, username TextField + Save, notes (add on top / toggle / delete with UNDO), each change re-saves the JSON; "Raw JSON saved on disk" panel proves what is stored.
- **Cold restart test:** add 2 notes, toggle dark mode, save a name, force-kill the app, open it again: everything is restored.

### Defense cheat-sheet (LW11)
- *What is SharedPreferences?* Small key-value storage on the device (Android: XML file, iOS: UserDefaults). For settings and small data.
- *Why `ensureInitialized()`?* `main()` is async and runs before `runApp()`; platform channels (used by SharedPreferences) need the Flutter binding to be ready.
- *Why read prefs before `runApp()`?* So the first frame already uses the saved theme. Otherwise the app starts light and flashes to dark.
- *Why `?? false` / `?? 'Guest User'`?* `getBool/getString` return null when the key does not exist yet (first launch).
- *How is a list saved?* A prefs value can only be a primitive or List<String>. We convert objects to Map (`toJson`), the list to text (`jsonEncode`), and back (`jsonDecode` + `fromJson`).
- *Is it secure?* No. Values are stored in plain text and can be read on a rooted/jailbroken device or from a backup. Passwords and tokens go to Keychain (iOS) / KeyStore (Android), e.g. `flutter_secure_storage`.
- *Limits?* Not for large or relational data (use SQLite/Hive/Isar), no queries, whole value is rewritten on each change.
- *Why does data survive a force-quit?* It is written to disk (a file), not kept in RAM.

## Product photos (how to change pictures)
Everything lives in **`lib/data/product_photos.dart`**: one line per product, `'id': 'https://link.jpg'`.
- Remove the `//` in front of a line and paste a direct image link to replace the drawing with a real photo.
- Edit or delete any line to change/remove a photo. No link or a broken link -> the drawn illustration is shown (the app never breaks).
- Photos appear on cards, product page, cart, favorites, catalog and the Outfit Builder flat lay.
- The mannequin (try-on) always uses drawings; flat lay uses photos.
- `Image.network(webHtmlElementStrategy: prefer)` makes any link work in Chrome too.

## LW10 - Cloud Product Explorer (REST API, tab "Cloud")
Live endpoint: `https://fakestoreapi.com/products` (`http: ^1.2.0`).
- `cloud/models/product.dart`: `Product` + `factory Product.fromJson` (`(json['price'] as num?)?.toDouble() ?? 0.0`, null-safe fallbacks).
- `services/product_api.dart`: `http.get(...).timeout(10 s)` in try/catch; `200` -> parse, `404` / `5xx` / offline / timeout -> friendly `ApiException`.
- `cloud/screens/product_explorer_screen.dart`: 3 UI states (Loading spinner -> `ListView.separated` + `RefreshIndicator` -> Error screen with **Retry Connection**), deep-link simulator.
- `cloud/screens/product_detail_screen.dart`: `Hero(tag: 'product_image_${id}')`, `PageView.builder` carousel with `1 / 3` counter and animated dots, category badge, description, sticky **Add to Cart**, Share bottom sheet with `narxoz://store/product/{id}` + Copy.
- Add to Cart goes into the same global `CartProvider` (LW9) through `cloud/mappers/store_product_mapper.dart`.
- The Cloud tab is built lazily: the API is called only when you open it.

### Defense cheat-sheet (LW10)
- *Why async/await?* Dart has one thread; a blocking request would freeze the UI (ANR). `Future` lets the UI keep drawing while the network works.
- *Why try/catch around await?* Airplane mode / DNS failure throws; without catch the app would crash or spin forever.
- *Why `as num` + `toDouble()`?* JSON `109` is an int, `109.95` a double; `as double` crashes on `109`.
- *Why a model instead of Map?* Typos in `map['titel']` fail at runtime; `product.title` fails at compile time.
- *Why timeout?* Without it a dead connection could wait for minutes.
- *Status codes:* 200 parse, 404 "not found", 500+ "server error, retry".
- *Why Hero tag with id?* Tags must be unique per item and equal on both screens.
- *Airplane-mode demo:* turn Airplane mode on -> pull to refresh / tap reload -> error screen -> turn it off -> **Retry Connection** -> data appears, no restart.

## LW9 - State Management with Provider (global cart + live badge)
- `providers/cart_provider.dart`: `CartProvider extends ChangeNotifier` (private `_items`, unmodifiable getter, `count`, `totalPrice`, `toggleItem`, `addItem`, `changeQty`, `removeItem`, `clear`, each ends with `notifyListeners()`).
- `main.dart`: `ChangeNotifierProvider(create: (_) => CartProvider(), child: ThreadlyApp())` - ABOVE `MaterialApp`.
- **Screen 1** `screens/quick_shop_screen.dart`: 6 products, toggle "Add to Cart" / "Remove", live AppBar badge (`Consumer`).
- **Screen 2** `screens/cart_screen.dart`: items, per-item remove, quantity +/-, total price, **Clear All**, Checkout.
- The whole app uses the same cart: product page, Outfit Builder ("Add look"), Feed badge and Profile counter.
- No parameters are passed between screens: both read the same provider.
- `context.watch` in `build()`, `context.read` in callbacks, `Consumer` for small sub-trees.

## LW8 - Dynamic Lists, Grids & Touch Interactions (Catalog tab)
`lib/screens/catalog_screen.dart` (+ `widgets/product_list_tile.dart`, `dismiss_background.dart`, `empty_catalog.dart`, `data/product_generator.dart`)
- **List Feed:** `ListView.separated` with thin `Divider` separators; row = avatar, title, category tag, rating, price.
- **Grid Catalog:** `GridView.builder`, 2 columns, `childAspectRatio: 0.72` (no overflow).
- **Toggle:** AppBar button switches List <-> Grid (same data list, fade transition).
- **Pull-to-refresh:** `RefreshIndicator` -> `await Future.delayed(1500 ms)` -> new product inserted at index 0 -> `setState`.
- **Swipe-to-delete:** `Dismissible(key: ValueKey(product.id))`, right-to-left, red background with `Icons.delete`.
- **UNDO:** floating `SnackBar` + `SnackBarAction('UNDO')` re-inserts the item at its original index.
- **Empty state:** icon + "Catalog is Empty" + **Reset Catalog** button restores seed data.

### Defense cheat-sheet (likely questions)
- *Why ListView.builder/separated instead of Column?* Column builds ALL children at once (eager); with thousands of items it wastes RAM and freezes the UI. The builder creates only visible rows (lazy) and recycles them.
- *What does childAspectRatio 0.72 mean?* width / height of each cell, so the cell is taller than wide (height = width / 0.72). The card content must fit that box, otherwise RenderFlex overflow.
- *Why ValueKey in Dismissible?* Flutter must know WHICH widget was removed; a stable unique key (the product id) ties the widget to its data. Without it, Dismissible throws "still part of the tree" errors or removes the wrong row.
- *Why remove the item inside onDismissed?* The dismissed widget is already gone from the screen; the data list must be updated in the same frame, otherwise the tree and data disagree.
- *Why must onRefresh return a Future?* RefreshIndicator shows the spinner until that Future completes.
- *How does UNDO restore the position?* We save `index` and the removed object, then `insert(index, removed)` inside `setState`.

## LAB 5 / LAB 6
- Detail screen: `Stack` cover + bookmark badge, `Row`/`Wrap`, sticky bottom bar, full-width **Add to Cart** (`Expanded`), no RenderFlex overflow.
- Registration: `Form`, `GlobalKey<FormState>`, validators, Terms checkbox, role dropdown, SnackBar + AlertDialog.

## Folder structure
```
lib/
├── main.dart
├── models/product.dart
├── data/products_data.dart
├── cloud/   (LW10: models, services, screens, widgets, mappers)
├── bloc/  (LW12: auth cubit, cart bloc)  ·  bloc_shop/ (LW12 screens)
├── services/device_gateways.dart  (LW13: camera, gallery, GPS)
├── storage/local_store.dart       (LW11: SharedPreferences)
├── providers/cart_provider.dart   (LW9), settings_provider.dart (LW11)
├── state/app_state.dart
├── utils/style_scorer.dart
├── screens/  root / feed / catalog / quick_shop / favorites / profile / product_detail / cart / outfit_builder / register
└── widgets/  product_card / product_image / garment_painter / mannequin / category_badge / rating_stars / bottom_action_bar
```

## Run
```bash
flutter create .
flutter pub get
flutter run              # phone / emulator
flutter run -d chrome    # as a website
flutter test
```

## Roadmap
REST API (catalog) → Database (saved looks) → BLoC (replace `AppState`).
