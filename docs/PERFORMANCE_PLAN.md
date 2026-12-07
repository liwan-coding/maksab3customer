# Native-Level Performance Plan

Tracking doc for making the Maksab customer app feel native (startup, scrolling, transitions, platform feel, size).
Audit date: 2026-11-19 (branch `kh/new-design`). Line numbers are from that snapshot and may drift — search by symbol if they don't match.

**How to use:** tick `[x]` when an item is merged, add a short note (commit hash / PR) after it. Work phases in order; within a phase, items are independent unless noted.

Status legend: `[ ]` todo · `[~]` in progress · `[x]` done · `[-]` dropped (say why)

---

## Phase 0 — Baseline (do first, ~1h)

- [x] Android baseline on Galaxy S25 Ultra (SM-S938B, Android 16, 120 Hz) — 2026-11-19. Flagship: understates jank vs mid-range; use for before/after only.
- [ ] Repeat on a mid-range Android device + an iPhone.
- [ ] Add store-screen and search-results scenarios to the benchmark.

**How to re-measure** (same device, phone awake/unlocked, app already past onboarding with a saved address):

```bash
# 1. Startup: first frame (writes build/start_up_info.json)
flutter run --profile --trace-startup -d <device>
# 2. Android cold start x3 (profile APK installed by step 1)
adb shell am force-stop om.thawani.user && adb shell am start -W -n om.thawani.user/com.sixamtech.sixam_mart_user.MainActivity
# 3. Home scroll benchmark (writes build/startup.json, build/home_scroll_down.json, build/home_scroll_up.json)
# --keep-app-running is REQUIRED: without it flutter drive uninstalls the app afterwards,
# wiping the onboarding/address state the benchmark needs.
flutter drive --profile --no-dds --keep-app-running --driver=test_driver/perf_driver.dart --target=integration_test/perf_home_scroll_test.dart -d <device>
# 3b. REAL-touch home scroll (preferred): swipes via adb input, test only records frames.
#     tester.fling injects synthetic events in a burst and is less realistic.
tool/perf_real_swipes.sh <device> [home|store|search]   # writes build/<screen>_scroll_real_input.json (+ _offsets.json proving it scrolled,
#   + <screen>_perf_start/mid.png screenshots). PERF_QUERY=<text> sets the search query (default "a").
#   Check _offsets.json travelled_px > 0: a run where the swipes landed before recording is invalid.
# 3c. Timeline trace of the synthetic scroll, to attribute slow frames:
flutter drive --profile --no-dds --keep-app-running --endless-trace-buffer --driver=test_driver/perf_driver.dart --target=integration_test/perf_home_trace_test.dart -d <device>
# 4. Size
flutter build apk --release --analyze-size --target-platform android-arm64
```

Jank % = frames where build **or** raster time > 8.33 ms (120 Hz budget), computed from `frame_build_times` / `frame_rasterizer_times` in the scroll JSON. The JSON's own `missed_*_budget_count` uses a 16 ms budget and undercounts on 120 Hz phones.

---

## Phase 1 — Quick wins, highest perceived impact (~1 day)

- [x] **1.1 Stop whole-app rebuilds** — `lib/main.dart:181-183`, `lib/theme/app_colors.dart:8`, `lib/theme/app_theme_builder.dart:61`
  - `GetMaterialApp` is wrapped in Theme/Localization/Splash `GetBuilder`s; each build calls `light()`/`dark()` → new `ThemeData`; `AppColors` has no `==`/`hashCode` → every `Theme.of` dependent rebuilds.
  - Fix: cache `_light`/`_dark` once in State; add `operator ==`/`hashCode` to `AppColors` (or cache it); drop `GetBuilder<SplashController>` around `GetMaterialApp` (gate web null-config with `id: 'app_root'`, updated only from `getConfigData`).
  - **Done:** `light()`/`dark()` memoised (`_light`/`_dark` top-level finals); `AppColors` got `==`/`hashCode`; root `GetBuilder<SplashController>` now has `filter: (c) => isWeb && c.configModel == null` so its update()s no longer rebuild the root on mobile.
  - **Not done (on purpose):** `notify: false` on card taps — `setModule` genuinely changes which module MainScreen shows, so silencing it changes behaviour. The root rebuild was the expensive part and is gone.
  - ~~Fix: `setModule(module, notify: false)` on card taps — `store_card.dart:62`, `store_card_with_distance.dart:56,261`, `food_item_card.dart:42`, `item_new_bottom_sheet.dart:1321`; also `getModules()` and `setRefreshing()` (`main_screen.dart:251,269`).~~
- [x] **1.2 Native transitions** — `lib/main.dart:205-206`
  - `defaultTransition: GetPlatform.isIOS ? Transition.cupertino : Transition.native`, `transitionDuration: 300ms`.
  - **Done:** iOS `Transition.cupertino`, Android `Transition.native`, 300 ms. Shared dialog (`custom_dialog.dart`) 500 ms linear scale-from-0 + `Opacity` → 250 ms fade + 0.92→1 scale (easeOutCubic); flip variant unchanged.
  - Not done: splash → home special transition (GetX `offNamed` has no per-call transition; 300 ms default is fine). Per-route `downToUp` 300 ms overrides left as is.
  - ~~Splash → home: `Transition.fadeIn`/`noTransition`.~~
  - Review per-route overrides in `route_helper.dart:586,590,620,641,650`.
- [x] **1.3 Flash-sale timer** — `lib/features/flash_sale/controllers/flash_sale_controller.dart:71,102`
  - Recompute `endTime.difference(DateTime.now())`, `update(['flash_timer'])`, cancel at zero, add `onClose`. Wrap only countdown text in `GetBuilder(id: 'flash_timer')`. Template: `happy_hour_controller.dart:266-288`.
  - **Done:** `_startCountdown(endTime)` — recomputes from end time, ticks `update([FlashSaleController.timerId])`, one full `update()` + cancel when ≤1 s, `onClose` cancels. Countdown widgets wrapped in id-scoped builders: shop header, details screen, `flash_sale_view_widget`, web view.
- [x] **1.4 Shared HTTP client** — `lib/api/api_client.dart:141,173,255` (+ delete)
  - `static final http.Client _client = http.Client();` → `_client.get/post/put/delete`. Add timeout to multipart `request.send()` (~:248). Consider 20–25s timeout instead of 40s.
  - **Done:** `static final http.Client _httpClient` for get/post/put/delete/multipart; multipart now has a 120 s timeout (was none). 40 s request timeout left unchanged.
- [x] **1.5 Unblock splash → home**
  - `lib/helper/splash_route_helper.dart:88` — don't `await getFavouriteList()` before `Get.offNamed`. Same in `splash_controller.dart:241` (`_mainConfigRouting`).
  - `lib/features/splash/screens/splash_screen.dart:58-61` & `:69-71` — config fetched twice; keep one call. Guard `handleInitialTopicSubscription()` (`splash_repository.dart:330`) with a once flag.
  - `splash_screen.dart:75-78` — move `initSharedData()`/address parsing from `build()` to `initState`.
  - `lib/features/home/screens/home_screen.dart:122` — don't `await getUserInfo()` before `getModules()` (:134).
  - ~~`home_screen.dart:125,127` — `getLastOrders` called twice; `:97,:100` `getBrandList` twice.~~ Audit was wrong: the two `getLastOrders` load different lists (`isHome` true/false) and the `getBrandList` calls are in mutually exclusive grocery/ecommerce branches.
  - **Done:** favourites no longer awaited (both places); duplicate `getConfigData` in splash `initState` removed; topic subscription once per process; address check moved from `build()` to `initState`; `getUserInfo()` no longer awaited in `HomeScreen.loadData`.
- [x] **1.6 Parallel startup** — `lib/main.dart:64-92`
  - Run `Firebase.initializeApp` and `di.init()` concurrently; move `NotificationHelper.initialize` + `onBackgroundMessage` to post-frame.
  - `lib/helper/language_loader.dart:75-81` — load active+fallback language with `Future.wait`. Decide if es/bn languages are needed (`app_constants.dart:549-550`).
  - **Done:** Firebase init + `di.init()` run concurrently (checked: DI is all `lazyPut`, no Firebase in constructors); initial language files read with `Future.wait`.
  - **Not done:** moving `NotificationHelper.initialize` post-frame (risk to notification-tap launch handling for little gain). **Open question for product:** drop es/bn languages?
- [~] **1.7 Release build config** — `android/app/build.gradle.kts:53`, `AndroidManifest.xml:36`
  - Sign release with `signingConfigs.getByName("release")` (currently debug key!).
  - `isMinifyEnabled = true`, `isShrinkResources = true` + proguard rules (Firebase/Facebook/Maps).
  - Remove `android:extractNativeLibs="true"`.
  - Move toolchain from Flutter master `3.51.0-0.1.pre` to stable.
  - **Done:** release uses the `release` signing config when `android/key.properties` exists, else debug + Gradle warning (no keystore on this dev machine). `isMinifyEnabled`/`isShrinkResources` + `proguard-rules.pro` (Flutter already ran R8 by default, so dex barely changed). `extractNativeLibs` removed. Release APK smoke-tested on device: launches, home loads, no crashes.
  - Note: APK *file* grew 33.2 → 49.9 MB because native libs are now stored uncompressed (expected with extractNativeLibs off; Play compresses for download, installed size drops).
  - **Open (needs owner):** provide release keystore / `key.properties` on the release machine; move to Flutter stable; `android:label="6amMart"` in the manifest should be the Maksab name; Facebook app id is dead (`OAuthException … Application has been deleted`).

---

## Phase 2 — Scrolling & rebuild smoothness (~3–5 days)

- [x] **2.1 Virtualize home "Explore stores"** — `lib/features/dashboard/widgets/explore_restaurant_section.dart:131-176`
  - Replace `SliverToBoxAdapter` → `PaginatedListView` → `Column` → shrinkWrap `ListView` with `SliverList.builder` + `ValueKey(store.id)`; paginate from scroll controller; `GetBuilder(id: 'explore_stores')`. Template: `category_item_screen.dart:288-296`.
  - **Done:** `FoodModuleExploreRestaurantsListWidget` is now a sliver (`SliverPadding` + `PaginatedSliverList`, `ValueKey(store.id)`); its `GetBuilder` has `filter: (storeModel, stores.length, offset)` so other StoreController updates no longer rebuild every card.
- [x] **2.2 Virtualize search results** — `lib/features/search/screens/section/search_result_section.dart:199,231,272,341,~304,697`
  - `CustomScrollView` + `SliverList.builder` instead of `SingleChildScrollView` + `Column(List.generate)`.
  - **Done:** all four tabs (services, items, stores, all) go through `_lazyPaginatedList` → `CustomScrollView` + `PaginatedSliverList`; `_ItemsSection`/`_ServicesSection` became `rows()` builders; store rows flattened with `ValueKey`. Not yet profiled (benchmark covers home only).
- [~] **2.3 Sliver version of PaginatedListView** — `lib/common/widgets/paginated_list_view.dart`
  - Add `PaginatedSliverList`; cache `isDesktop` in `didChangeDependencies` (not per scroll tick, :48); don't rebuild `_offsetList` in `build` (:88-94). Migrate mobile users (17 files: `all_stores_screen.dart:202`, `store_item_search_screen.dart:115`, …).
  - **Done:** `PaginatedSliverList` added (same 10/page, 1-based offset rules; resets on reload). Migrated: explore stores, search results. **Remaining:** the other 15 `PaginatedListView` users.
- [x] **2.4 Scroll-driven setState → ValueNotifier**
  - `main_screen.dart:113-120` (`_isSearchPinned` passed into all module screens; reduce `findRenderObject`/`localToGlobal` per frame).
  - `dashboard_screen.dart:109-118` (nav bar visibility) + use `MediaQuery.viewInsetsOf` (:239).
  - `store_screen.dart:231` (`_showBackToTop`).
  - **Done:** MainScreen search/filter pin, back-to-top and header-scrolled-out are `ValueNotifier`s; module screens take `ValueListenable<bool>? isSearchPinned` via `InFeedSearchHeader`; status bar via `ListenableBuilder`. Dashboard `_navBarVisible` notifier (FAB, fade strip, nav pill) + `MediaQuery.viewInsetsOf`. Store `_showBackToTop` notifier. Not done: `findRenderObject`/`localToGlobal` per scroll frame in MainScreen (cheap on device; revisit if it shows in profiles).
- [~] **2.5 Scoped `update()` ids** — start with StoreController (59 bare updates), ItemController (61)
  - Per-section ids for `features/dashboard/modules/*` (e.g. `food_module_screen.dart` ~173,208,225,237) and the 32 `GetBuilder<StoreController>` in dashboard/home.
  - `store_screen.dart:631-649` — scope the 3 nested builders; move `setCategoryList()` (:640) out of `build`.
  - **Done (via `filter`, not ids):** 12 section builders in food/grocery/pharmacy/shop module screens rebuild only when their visibility flips (verified each section's content has its own builder). Skipped: builders computing more than one value (grocery quick delivery, pharmacy quick/verified, basic medicine). **Remaining:** store screen nested builders (`store_screen.dart:631-649`), `setCategoryList()` in build.
- [~] **2.6 Remove saveLayer Opacity on scroll paths**
  - `store_screen.dart:524,559,567,584` — opaque cover + `ColoredBox` overlay with alpha; title via text color alpha.
  - `dashboard/widgets/common_widget/store_card.dart:50` — static `Opacity(.88)` → `Image(opacity:)` / overlay.
  - `common/widgets/item_new_bottom_sheet.dart:569-722` — 6 scroll-linked Opacity → color alpha / `FadeTransition` on `ValueNotifier`.
  - **Done:** store cover — opaque cover + `cardColor` overlay with alpha (visually identical), `Offstage` at 0. **Remaining:** `store_card.dart:50` static Opacity, `item_new_bottom_sheet.dart` scroll-linked Opacity.
- [~] **2.7 Stop perpetual animations**
  - `dashboard_screen.dart:698` (`_JumpingPromo`), `ai_chat_bot_floating_button_widget.dart:53`, `main_screen.dart:509` — `forward()` + delayed re-trigger guarded by `mounted && TickerMode`.
  - `food_module_home_controller.dart:24` hint timer — pause on app background / covered route; `update(['hint'])`.
  - Shimmer: one `Shimmer` per section skeleton, not per tile (e.g. `home/widgets/views/category_view.dart:354`).
  - Delete dead `lib/common/widgets/animated_search_hint_text.dart`.
  - **Done:** `_JumpingPromo` runs only the 0.7 s hop then a 1.9 s timer (no idle frames) + RepaintBoundary; AI sparkle is paint-only (`CustomPainter(repaint:)`) in its own layer; search hint timer pauses while app hidden (`AppLifecycleListener`); dead `animated_search_hint_text.dart` deleted. Left: ride ripple (only during an active ride). **Deferred:** shimmer-per-section (133 files; only while loading).
- [x] **2.8 Off-main-thread JSON** — `lib/api/api_client.dart:300`
  - `compute(jsonDecode, body)` above `JsonParseHelper.isolateThresholdBytes` (non-web). Extend `rawBody` path to store lists, popular/latest/recommended, config. Remove `Get.find<SplashController>()` from `ItemModel.fromJson` so it can move off-isolate.
  - **Done:** `handleResponse` is async; bodies ≥ 32 KB decode via `compute(jsonDecode)` (non-web). Callers now `return await` so errors stay inside their try. `fromJson` still on main isolate.
- [~] **2.9 Card build() cost**
  - `featured_store_card.dart:33-34,367` — `Map<int,String>` for category names in CategoryController.
  - `card_design/item_card.dart:112,166,172,182` — precompute availability/price.
  - `helper/date_converter.dart` — `static final DateFormat` instances.
  - `RepaintBoundary` around autoplay carousels (`banner_view.dart`, `middle_section_banner_view.dart`, `navbar_promo_banner.dart`).
  - `ValueKey(id)` on paginated cards; `itemExtent`/`prototypeItem` on fixed-height lists.
  - **Done:** `DateConverter` caches `DateFormat` per pattern+locale (65 sites); `RepaintBoundary` around home autoplay carousels (`banner_view.dart`, both sliders in `banner_slider.dart`). **Skipped:** category-name map (list is tens of items — microseconds). **Remaining:** item_card availability/price precompute, itemExtent on fixed rows.
- [x] **2.10 Leaked ScrollControllers in build()** — `popular_item_view.dart:44`, `top_offers_near_me.dart:37`, `new_on_mart_view.dart:55`, `views/category_view.dart:20,154,260`, `order_view_widget.dart:25` — remove unused ones / make Stateful + dispose.
  - **Done:** `FoodModuleExploreRestaurantsListWidget` is now a sliver (`SliverPadding` + `PaginatedSliverList`, `ValueKey(store.id)`); its `GetBuilder` has `filter: (storeModel, stores.length, offset)` so other StoreController updates no longer rebuild every card.

---

## Phase 3 — Images & network polish (~1–2 days)

- [x] **3.1 Fix 100×100 decode fallback** — `lib/common/widgets/custom_image.dart:27-28`
  - Pass only one axis when sizes are missing (keeps aspect ratio); banners pass `cacheWidth: ImageCacheHelper.widthPixels(context, double.infinity)`. Affected: `banner_view.dart:102`, `brands_view_widget.dart:47`, `category_view.dart:58`, `flash_sale_card_widget.dart:112`, `preference_screen.dart:74`, …
  - **Done:** one decode axis (box's longer side) so the photo keeps its aspect ratio — **also fixes a stretch bug**: with both `memCacheWidth`+`memCacheHeight`, `ResizeImage` (policy `exact`) resized to exactly w×h, i.e. images were distorted like `BoxFit.fill` before `cover` was applied. Unknown size → screen width (was 100×100 → blurry). `BoxFit.fill` and explicit cacheWidth/Height callers unchanged.
- [x] **3.2 Store cover** — `store_screen.dart:2128` `Image.network` → `CustomImage` with cacheWidth; same for `item_info_section.dart:163`.
  - **Done:** `_StoreCoverImage` → `CustomImage` with `cacheWidth` pinned to screen width (its `height` changes every frame during header collapse and must not change the cache key). Order item thumbnail → `CachedNetworkImage` (kept its icon fallback).
- [-] **3.3 Banner reload flicker** — `banner_controller.dart:83` keep old list until new arrives (no shimmer flash).
  - **Dropped:** not a bug — `getBannerList(reload)` nulls the list without `update()`, so no shimmer frame is shown; and the null is what stops the previous module's banners showing after a module switch.
- [-] **3.4 Image cache cap** — `PaintingBinding.instance.imageCache.maximumSizeBytes = 80 << 20;` precache logo + first banner.
  - **Dropped for now:** Flutter's default cache is already 100 MB / 1000 images; a lower cap only adds evictions (re-decodes) on this flagship. Revisit with a low-RAM device profile.
- [ ] **3.5 Fewer simultaneous home requests** — `home_screen.dart:85-133` (~22 parallel); move remaining modules to `loadCriticalModuleData` + `LazySliver`.
  - Not started: needs per-module review of which sections are above the fold; risk of empty sections. Lazy modules (food/grocery/ecommerce/pharmacy) already do this.
- [ ] **3.6 Skip redundant zone fetch** — `main_screen.dart:77-82` when saved address already has zone.
  - Not started: `getZone(updateInAddress: true)` refreshes zone ids if zones change server-side — skipping it needs a product decision (staleness window).
- [~] **3.7 DI / DB minor** — `get_di.dart:346-818` construct repos inside `lazyPut` closures; `db_helper.dart:6-13` use `insertOnConflictUpdate`.
  - **Done (DB):** `AppDatabase.upsertCacheResponse` — single INSERT … ON CONFLICT(end_point) DO UPDATE instead of SELECT + INSERT/UPDATE. **Not done:** DI repo construction inside lazyPut (~5–15 ms total, low value).
- [ ] **3.8 (optional) HTTP/2** — `cronet_http` (Android) / `cupertino_http` (iOS).
- [ ] **3.9 SVG bug** — `custom_asset_image_widget.dart:18` swaps width/height.
  - **Confirmed bug, not fixed:** SVG branch passes `width: height, height: width`. Several call sites use non-square sizes, so fixing it changes their layout — needs a visual pass (layout bug, not performance).
- [x] **3.10 Bunny Optimizer edge resize** — `lib/helper/bunny_image_helper.dart` (new), `custom_image.dart`, `image_viewer_screen.dart`, `image_gallery_dialog.dart`, `item_media_dialog.dart`, `order_info_widget.dart`, `prescription_section.dart`, `item_info_section.dart`.
  - Origin images were downloaded at full resolution and only resized at decode time (`memCacheWidth`/`memCacheHeight`); 3.1's own axis logic was already computing the right target size, it just wasn't reaching the network request.
  - **Done:** `BunnyImageHelper.resize(url, width:, height:)` appends `?width=&height=&quality=80&format=auto` (snapped to 100px buckets to limit distinct edge-cached variants) when the URL's host matches `AppConstants.baseUrl`'s host; no-ops for other hosts (e.g. the unsplash mock images in the new-design home widgets). Wired into `CustomImage` using the same `decodeWidth`/`decodeHeight` it already computes. Full-screen pinch-zoom viewers (`PhotoViewGallery`/`PhotoView` call sites) use `BunnyImageHelper.screenResize` (physical screen width × 2 for zoom headroom) since they bypass `CustomImage`.
  - Requires the Bunny pull zone's Optimizer add-on enabled (confirmed on for this project) and ideally "sort query string" caching so param order doesn't fragment the edge cache.
  - **Not done:** `store_registration_screen.dart`/`rider_registration_screen.dart`/etc. `Image.network` sites were left alone — those preview a just-picked local file (blob URL on web), not a Bunny-hosted image.

---

## Phase 4 — Native look & feel (~2–3 days)

- [ ] **4.1 Respect text scaling** — `main.dart:208`: `MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1, maxScaleFactor: 1.3)` (or `MediaQuery.withClampedTextScaling`); QA layouts at 1.3. Migrate hot `MediaQuery.of(context)` → `sizeOf`/`paddingOf` (153 sites).
- [ ] **4.2 Edge-to-edge Android** — remove global `SafeArea(bottom: isAndroid)` (`main.dart:209-210`); handle insets per screen (bottom nav, sticky CTAs, sheets); transparent nav bar.
- [~] **4.3 Predictive back (Android)** — `customTransition` using `PredictiveBackPageTransitionsBuilder` on Android; `android:enableOnBackInvokedCallback="true"`; retest 16 `PopScope(canPop:false)` sites.
  - **Done:** `android:enableOnBackInvokedCallback="true"` added to `MainActivity` in `AndroidManifest.xml`. **Still open:** the `PredictiveBackPageTransitionsBuilder` custom page-transition theming, and retesting the 16 `PopScope(canPop:false)` sites against predictive back's partial-pop gesture.
- [x] **4.4 Platform scroll physics** — remove forced `BouncingScrollPhysics` (128 sites); use platform default / `AlwaysScrollableScrollPhysics` where refresh needs it.
  - **Done:** removed all but 1 of ~127 sites across the whole app. First pass: 84 sites in `lib/features/home/`, `lib/features/dashboard/`, `lib/features/store/`, `lib/features/search/`. Second pass: remaining ~42 sites in auth/verification forms, cart/checkout, item galleries/sheets, order/parcel widgets, offer/flash-sale carousels, support/html/profile pages — all removed to fall back to platform-default physics (`null`/omitted), the 4 `isScrollable ? Bouncing : Never` conditionals changed to `isScrollable ? null : Never`, and the 3 `PhotoViewGallery.builder(scrollPhysics: ...)` sites dropped the param entirely (it's optional/nullable, defaults to the gallery's own platform-appropriate `PageView` physics).
  - **Deliberately left as-is:** `set_parcel_information_bottom_sheet.dart:298` (`_ChipRow`) — has an explicit in-code comment about trackpad/mouse drag on web/desktop; left alone rather than guess at its reasoning. `guest_track_order_screen.dart:52` is already commented out.
- [~] **4.5 Adaptive widgets** — `RefreshIndicator.adaptive` (21), `Switch.adaptive`, `CircularProgressIndicator.adaptive()`, `showAdaptiveDialog`, adaptive date picker (`store_registration_screen.dart:469,1144`).
  - **Done:** `CircularProgressIndicator` → `.adaptive()` (126 occurrences, 102 files) and `RefreshIndicator` → `.adaptive()` (21 occurrences, 20 files); 12 sites needed `color:` → `valueColor: AlwaysStoppedAnimation<Color>(...)` since `.adaptive()` only exposes `valueColor`. **Still open:** `Switch.adaptive`, `showAdaptiveDialog`, the adaptive date picker at `store_registration_screen.dart:469,1144`.
- [x] **4.6 Haptics** — `HapticFeedback.selectionClick()` on add-to-cart, quantity stepper, tab/module change; `lightImpact()` on favourite.
  - **Done:** `selectionClick()` already in place (`quantity_button.dart`, `cart_quantity_button.dart`, `quantity_button_widget.dart`, `dashboard_screen.dart._setPage`). Added `lightImpact()` on favourite toggle at all 9 tap sites: shared widgets `custom_favourite_widget.dart`, `add_favourite_view.dart`, plus inline toggles in `item_new_bottom_sheet.dart`, `item_title_view_widget.dart`, `item_image_view_widget.dart`, `item_details_new_screen.dart`, `store_description_view_widget.dart`, `store_screen.dart` (`_StoreFavouriteCircleButton`), `popular_store_view.dart`. `flutter analyze` clean; `flutter build apk --debug` succeeded.
- [~] **4.7 Theme** — splashFactory: InkRipple done (all platforms; no measurable effect). appBarTheme.systemOverlayStyle still open. — `app_theme_builder.dart:35-62`: `splashFactory: isIOS ? NoSplash.splashFactory : InkRipple.splashFactory`; `appBarTheme.systemOverlayStyle`.
- [ ] **4.8 Status bar tint** — `home_status_bar_tint.dart:42-44` behavior vs comment mismatch under modals; decide intended behavior.
- [x] **4.9 Native splash** — `flutter_native_splash` (logo + brand bg, `android_12:`), replacing white `launch_background.xml` / missing `values-v31`.
  - **Done:** `flutter_native_splash: ^2.4.8` added (dev-only); config in `pubspec.yaml` uses `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` (the current Maksab bag/M mark — `logo.png` is stale "6amMart" branding, not used) with the brand's exact light/dark backgrounds (`#F3F4F6` / `#0F1115`). Generated `values-v31`/`values-night-v31` styles (Android 12+ splash API) plus legacy `drawable*/launch_background.xml` for older OS versions, and iOS/web splash as a side effect of the generator. Verified on-device (S25 Ultra, both light and dark system theme): native icon now paints immediately at process start, no blank-white frame before Flutter's first paint.
  - Needed `dependency_overrides: archive: ^4.7.1` — `image` (pulled in transitively) needs `ZLibDecoder.decodeLazy` (archive 4.4.0+); the solver otherwise kept the already-locked 4.0.9. `lottie` (the only runtime consumer of `archive`) declares `^4.0.0`, so this stays within its own stated range.
  - **Separate, pre-existing finding (not fixed):** once the native splash hands off, Flutter's own in-app splash screen widget still shows the old "6amMart" hexagon logo (`assets/image/logo.png`) and hardcoded "6amMart" text — same stale branding already flagged in 1.7 for `android:label`. Needs a real Maksab wordmark asset before it can be swapped; left alone here since guessing at a replacement image would be wrong.

---

## Phase 5 — App size & dependencies (~1–2 days)

- [ ] **5.1 GIFs (~7 MB)** — `ongoing_animation.gif` (2.09 MB), `processing.gif` (1.72 MB), `congratulation_dark/light.gif` (~1.9 MB), `rider/car_animate.gif` (494 KB); duplicate `taxi_completed.gif` == `rider/ride_success.gif`. Convert to Lottie / animated WebP; meanwhile add `cacheWidth` to their `Image.asset` calls (`order_banner_view_widget.dart:29,59`, `order_details_status.dart:220`, `order_successful_screen.dart:193`, `congratulation_dialogue.dart:29`).
- [ ] **5.2 PNG → WebP** — `spanish.png` (218 KB), `flash_sell_bg.png` (339 KB), other large PNGs in `assets/image` (14 MB total).
- [ ] **5.3 Remove unused deps** — `syncfusion_flutter_datepicker` (0 uses), `open_file` (0 uses).
- [ ] **5.4 Consolidate duplicates** — one YouTube player (`youtube_player_iframe`), one carousel (`carousel_slider` vs `card_swiper`), drop `loading_animation_widget` (1 use), `chewie` (1 use), one bottom-sheet pkg; evaluate `location` vs `geolocator` (keep GPS-enable prompt); `universal_html` → `package:web`.
- [ ] **5.5 ABI / AAB** — ship AAB or `abiFilters arm64-v8a, armeabi-v7a`.

---

## Phase 6 — Screen-open delays & interaction lag (audit 2026-12-07)

User reported lag/delay "in some screens". The build on the phone that day was a **debug** build (`kernel_blob.bin` present), so judge how it feels only on `--profile`/`--release`. This is a static audit of the screens Phases 1–5 didn't cover, and the main findings were checked against the code. Most of the "lag" is **waiting**, not dropped frames: network calls made one after another, spinners shown while the data is already in memory, and whole-screen rebuilds.

### 6A — Waiting on the network (biggest perceived delay)
- [ ] **6.1 Cart add/update waits for 3 network round trips in a row** — `cart_controller.dart` `addToCartOnline`/`updateCartOnline` await `getAllCarts()` (get-all + one call per store) before clearing `_isLoading`, so the sheet/button spins until all of it finishes. Fix: apply the returned cart, `update()`, then run `getAllCarts()` without awaiting.
- [ ] **6.2 +/- stepper frozen on every tap** — `setQuantity` → `updateCartQuantityOnline` → `getAllCarts` → `Future.delayed(200ms)`, with the buttons disabled while `isLoading`. Callers: `item_details_new_screen.dart:569,653`, `quantity_button_widget.dart:36,39`, `cart_new_item_widget.dart:167,185`, bundle tiles. Fix: use the debounced `changeQuantity` (or an optimistic update) and drop the 200 ms.
- [ ] **6.3 Card "+" waits for `getItemDetails`** before deciding whether to add directly or open the sheet — `item_controller.dart` `itemDirectlyAddToCart`. Fix: decide from the list item's variations.
- [ ] **6.4 Dashboard tabs recreated on every switch** — `dashboard_screen.dart:287` uses `PageView.builder` + `jumpToPage`, and only MainScreen keeps itself alive. Favourite/Offers clear their lists, so they shimmer and refetch on every visit; Orders refetches. Fix: `AutomaticKeepAliveClientMixin`, and fetch only when null or stale.
- [ ] **6.5 Order details: 2 round trips in a row, a duplicate request, and a flip back to the loader** — `order_details_new_screen.dart:85-96` awaits `trackOrder`, fires `timerTrackOrder` (the same request), then `getOrderDetails`, which sets `_trackModel = null`. Fix: `Future.wait` both, drop the immediate `timerTrackOrder`, pass the `OrderModel` via arguments.
- [ ] **6.6 Order tracking waits for a GPS fix + geocode + zone lookup first** — `order_tracking_screen.dart:51-56`; `getCurrentPosition(high)` has no `timeLimit`. Fix: fetch the order first; don't await location, or use last-known position / `timeLimit`.
- [ ] **6.7 Address change has a hard-coded 1 s delay** — `location_controller.dart:~391` waits `Future.delayed(1000ms)` after `getModules`, then awaits `getFavouriteList()` before home reloads.
- [ ] **6.8 Store open: other requests wait for `getStoreDetails`** — `store_screen.dart:~189`. Banners/BOGO/recommended only need the store id. Fix: fire them in parallel, and pass the tapped `Store` so the header paints immediately.
- [ ] **6.9 Cart / global cart open behind a spinner** although the cart is already in memory — `cart_screen.dart:141-157` (1–2 awaited `getCartDataOnline`), `global_cart_screen.dart:90-93`. Fix: show the cached cart, refresh in the background.
- [ ] **6.10 Checkout's first paint waits on a chain of calls** — `checkout_controller.dart:523-551` always refetches store details, which also clears `_store` and rebuilds the store screen behind it; distance is only computed after that. Fix: reuse the store when the id matches.
- [ ] **6.11 Item details / bottom sheet show a spinner although the tapped `Item` is already in hand** — only the id is passed, and `getItemDetails` clears `_item`. Reviews are fetched with `limit: 100`. Fix: show the list item immediately and refresh in the background.
- [ ] **6.12 Category items: sub-categories are fetched first, then items** — `category_item_screen.dart:41`, `category_controller.dart:95-107`. Tab switches clear the lists.
- [ ] **6.13 Map pick / add address: zone lookup, then geocode, in sequence** — `location_controller.dart:257-283`. Fix: `Future.wait`.
- [ ] **6.14 `getUserInfo()` refetched with no guard** when chat, conversation, add-address, loyalty or parcel screens open.

### 6B — Rebuild scope / jank
- [ ] **6.15 Item details: whole screen inside `GetBuilder<CartController>` + `GetBuilder<ItemController>`** (`item_details_new_screen.dart:148`). Rebuilt on every image swipe, variation/qty tap, review load and cart update.
- [ ] **6.16 Item details "also love" section calls `getStoreItemList(storeId,1,'all',true)`** (`:~2410`). That clears `_storeItemModel` and calls a bare `update()`, so the store screen behind resets to shimmer mid-transition and loses its scroll/filter. Fix: use a separate field.
- [ ] **6.17 Shared `ItemController.item`** — "+" on an also-love card swaps the open details page to another item, and back from item B still shows B. Fix: per-screen state.
- [ ] **6.18 Store screen root wrapped in 3 unfiltered builders** (`store_screen.dart:643-661`, plan 2.5). Also `showButtonAnimation` does a bare `update()` 3 s later from an uncancellable `Future.delayed`.
- [ ] **6.19 Carousel `height` changes every scroll frame**, and carousel_slider's `didUpdateWidget` then creates a new `PageController` each frame — `store_screen.dart:540` (store banner) and `item_new_bottom_sheet.dart:579`. Fix: fixed height + clip.
- [ ] **6.20 Order polling every 10 s that never stops, with a bare `update()`** — `order_details_new_screen.dart:98-107`, `order_tracking_screen.dart:85-120` (the timer also restarts on resume even with websockets on). Each poll rebuilds the dashboard shell, the order list and the details map. Fix: stop on a final status, pause when the route is covered, `update(['track'])`.
- [ ] **6.21 Tracking map `zoomToFit` zooms out in 0.1 steps**, with 3 platform calls per step (`order_tracking_screen.dart:479-502`), which visibly stutters. Fix: one `newLatLngBounds` call.
- [ ] **6.22 Marker bitmaps decoded from PNG on every tick** — `helper/marker_helper.dart` has no cache and is called on every poll and every Pusher event.
- [ ] **6.23 Checkout: 4 nested builders around everything, 54 bare `update()`s, tip field calls `update()` per keystroke, side effects + prints in `build`** (`checkout_screen.dart:228-455`).
- [ ] **6.24 Lists that build every item up front** — `offer_screen.dart:307-462`, `home/screens/all_stores_screen.dart:165-229`, `store/screens/all_store_screen.dart`, `store_item_search_screen.dart`, `brands_product_screen.dart`, `popular_item_screen.dart`, `favourite_screen.dart` (+ `indexOf` per card), `notification_screen.dart` (date parsing inside the sort comparator, prefs write in `build`), wallet/loyalty history. Fix: migrate to slivers (plan 2.3).
- [ ] **6.25 Video in item details / sheet initialises and autoplays during the page transition**, with a `setState` on every player tick (`item_image_view_widget.dart:335-397`).
- [ ] **6.26 `_waitForModule` always shows a loader frame** (`route_helper.dart:1295`) even when `checkModuleId` returns immediately, so the screen's first build lands mid-transition. Fix: return `child` directly on the fast path.
- [ ] **6.27 Cached responses run `jsonDecode` on the main isolate** — store/item/category/reels repositories.

### 6C — Bugs found on the way
- [ ] **6.28 Flash-sale details never loads page 2+** — `flash_sale_details_screen.dart:57-62`: the scroll controller is never attached.
- [ ] **6.29 Cart "add more items" pushes StoreScreen twice** — `cart_screen.dart:380-384` calls `toNamed` then `offNamed`.
- [ ] **6.30 Add-address overwrites the user's edits on every map update** — `add_address_screen.dart:160` sets `_addressController.text` in `build`.
- [ ] **6.31 Cleanup** — dead file `dashboard/widgets/common_widget/store_card.dart` (unused; drop it from 2.6). Stray `print`s in build paths: `item_details_new_screen.dart:1007`, `zone_free_delivery_helper.dart:25,34` (called from the cart build), the route_helper builder.

---

## Results

Device: Galaxy S25 Ultra, Android 16, 120 Hz, profile mode (size: release).

| Metric | Baseline (2026-11-19) | After P1 | After P2 | After P3–5 |
|---|---|---|---|---|
| Android cold start `am start -W` TotalTime (avg of 3) | 508 ms (513 / 493 / 517) | 518 ms (534 / 518 / 501) — no change, within noise | | |
| Flutter time to first frame (`--trace-startup`) | 170 ms (raster 239 ms) | **99 ms (raster 157 ms)** | | |
| `main()` → MainScreen mounted (benchmark, warm process) | 205 ms ¹ | 205 ms ¹ | | |
| Home scroll **down** — jank % @120 Hz (12 flings, 2332 frames) | 0.51 % (12) | 0.47 % (11) | 0.64 % (15) — noise | | |
| Home scroll down — avg / p99 / worst build | 0.70 / 2.38 / 10.7 ms | 0.74 / 2.33 / 9.3 ms | 0.77 / 2.27 / 9.9 ms | | |
| Home scroll down — avg / p99 / worst raster | 1.86 / 5.33 / 23.2 ms | 1.75 / 5.17 / 24.1 ms | 2.07 / 5.30 / 27.2 ms | | |
| Home scroll **up** — jank % @120 Hz (6 flings, 840 frames) | **4.52 % (38; 34 build-bound)** | **1.19 % (11; 7 build-bound)** | 1.18 % (11; 6 build-bound) | | |
| Home scroll up — avg / p99 / worst build | 2.06 / 10.6 / 13.9 ms | 1.28 / 6.37 / 14.8 ms | 1.31 / 5.64 / 14.9 ms | | |
| Home scroll up — avg / p99 / worst raster | 1.83 / 4.98 / 27.1 ms | 1.81 / 5.12 / 22.2 ms | 2.00 / 5.13 / 20.2 ms | | |
| Search results scroll (3 pages) | not yet measured | | | |
| Store screen scroll | not yet measured | | | |
| Release APK, arm64 | 33.2 MB (flutter_assets 13 MB, native 13 MB, dex 3 MB; Dart AOT 17 MB decompressed) | 49.9 MB file — native libs now stored uncompressed (extractNativeLibs off); not comparable, measure Play download size via AAB instead | | |

¹ Measures when MainScreen first mounts (start of the 700 ms transition), not when content is loaded — treat as a lower bound.

**Real-touch home scroll (tool/perf_real_swipes.sh), 2026-11-20** — scroll travelled ~5.6k px each run:

| Variant | Jank @120 Hz | Raster > 16.7 ms | Worst raster | Raster p99 |
|---|---|---|---|---|
| After P2 (Material 3 stretch overscroll) | 1.04 % (30) | 17 | 25.3 ms | 5.5 ms |
| + InkRipple instead of InkSparkle | 1.10 % (32) | 17 | 22.4 ms | 5.4 ms |
| Overscroll indicator off (experiment) | 0.45 % (11) | 0 | 6.7 ms | 2.7 ms |
| **Glow overscroll on Android (shipped)** | **0.07 % (2)** | **0** | **7.5 ms** | **3.3 ms** |

Finding: the remaining visible hitches were **Android's stretch overscroll** — every edge hit (top/bottom, pull-to-refresh) rendered the whole feed into a saveLayer + runtime shader, ~20 ms. Fixed with `AppScrollBehavior` (glow on Android, defaults elsewhere). Also: the integration-test harness builds the semantics tree by default (`semanticsEnabled: true`), ~0.8 ms/frame users don't pay — all perf tests now pass `semanticsEnabled: false` (synthetic numbers before this were slightly pessimistic on build time).

**Other screens, real touch, glow overscroll (2026-11-20):**

| Screen | Scrolled | Jank @120 Hz | Worst build / raster |
|---|---|---|---|
| Store (Demo Store, ~1.5k px list) | 3.8k px | 0.05 % (1) | 8.9 / 7.2 ms |
| Search results ("a", 10 results, 123 px list) | 0.2k px | 0.05 % (1) | 5.1 / 8.4 ms |

Caveat: the demo backend has ~10 products / 1 store, so long-list paths (deep explore pagination, long search results, big stores) can't be stressed here — re-run against production-sized data before calling Phase 2 verified.

**After P2:** home numbers flat (Phase 2 targeted paths this benchmark barely exercises: deep explore pagination, search, store screen, idle frames). Remaining visible stutter is ~16 raster frames at 17–27 ms per run → next: timeline trace to attribute them (image decode/upload vs layers).

**Baseline observations**
- Scroll-up jank is **build-bound** (widget rebuilds), not raster — consistent with search pin/unpin `setState` rebuilding all module screens (2.4) and whole-app rebuilds (1.1).
- Scroll-down raster spikes (10 frames > 16.7 ms) likely image decode / first paint of new sections during pagination (3.1, 2.6).
- Log confirms duplicate work at startup: `Topic Subscription Successful` printed twice (1.5).
- Facebook SDK logs `OAuthException … Application has been deleted` on every launch — the FB app id is dead; remove or replace (adds startup work + network for nothing).

## Log

- 2026-12-07 — Screen-lag audit (item/cart, checkout/orders, store/category, navigation) → Phase 6. The build installed on the phone was a debug build.
- 2026-11-19 — Audit completed, plan created.
- 2026-11-20 — Real-touch store + search runs: both smooth (0.05 % jank) but demo data is too small to stress long lists.
- 2026-11-20 — Traced remaining hitches to Android stretch overscroll (saveLayer + shader per edge hit); switched to glow via `AppScrollBehavior` → real-touch jank 1.04 % → 0.07 %, 0 raster frames > 16.7 ms. Added real-input benchmark + trace tests, semantics off in perf tests. InkRipple splash adopted (4.7) though it measured no difference.
- 2026-11-20 — After-P2 home benchmark recorded (flat). User-reported lag was on a **debug** build (kernel_blob.bin, JIT); profile build installed for hands-on check.
- 2026-11-20 — Phase 2 code mostly done (see notes); device numbers pending — benchmark run uninstalled the app (fixed: `--keep-app-running`), app needs onboarding again.
- 2026-11-20 — Phase 1 done except 1.7 owner items (keystore, Flutter stable). After-P1 numbers recorded (single run each; S25 Ultra).
- 2026-11-19 — Phase 0 Android baseline recorded (S25 Ultra). Added `integration_test/perf_home_scroll_test.dart` + `test_driver/perf_driver.dart`.
