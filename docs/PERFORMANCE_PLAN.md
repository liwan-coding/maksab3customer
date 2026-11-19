# Native-Level Performance Plan

Tracking doc for making the Maksab customer app feel native (startup, scrolling, transitions, platform feel, size).
Audit date: 2026-11-19 (branch `kh/new-design`). Line numbers are from that snapshot and may drift — search by symbol if they don't match.

**How to use:** tick `[x]` when an item is merged, add a short note (commit hash / PR) after it. Work phases in order; within a phase, items are independent unless noted.

Status legend: `[ ]` todo · `[~]` in progress · `[x]` done · `[-]` dropped (say why)

---

## Phase 0 — Baseline (do first, ~1h)

- [ ] Run `flutter run --profile` on a mid-range Android device + an iPhone; record in DevTools:
  - cold start → first frame, and splash → interactive home (stopwatch / timeline)
  - home scroll (explore stores, 3+ pages loaded): avg/worst UI & raster frame times, jank %
  - store screen scroll, search results scroll (3+ pages)
  - release APK size (`flutter build apk --release --analyze-size`)
- [ ] Paste numbers in the **Results** table at the bottom.

---

## Phase 1 — Quick wins, highest perceived impact (~1 day)

- [ ] **1.1 Stop whole-app rebuilds** — `lib/main.dart:181-183`, `lib/theme/app_colors.dart:8`, `lib/theme/app_theme_builder.dart:61`
  - `GetMaterialApp` is wrapped in Theme/Localization/Splash `GetBuilder`s; each build calls `light()`/`dark()` → new `ThemeData`; `AppColors` has no `==`/`hashCode` → every `Theme.of` dependent rebuilds.
  - Fix: cache `_light`/`_dark` once in State; add `operator ==`/`hashCode` to `AppColors` (or cache it); drop `GetBuilder<SplashController>` around `GetMaterialApp` (gate web null-config with `id: 'app_root'`, updated only from `getConfigData`).
  - Fix: `setModule(module, notify: false)` on card taps — `store_card.dart:62`, `store_card_with_distance.dart:56,261`, `food_item_card.dart:42`, `item_new_bottom_sheet.dart:1321`; also `getModules()` and `setRefreshing()` (`main_screen.dart:251,269`).
- [ ] **1.2 Native transitions** — `lib/main.dart:205-206`
  - `defaultTransition: GetPlatform.isIOS ? Transition.cupertino : Transition.native`, `transitionDuration: 300ms`.
  - Splash → home: `Transition.fadeIn`/`noTransition`.
  - Review per-route overrides in `route_helper.dart:586,590,620,641,650`.
- [ ] **1.3 Flash-sale timer** — `lib/features/flash_sale/controllers/flash_sale_controller.dart:71,102`
  - Recompute `endTime.difference(DateTime.now())`, `update(['flash_timer'])`, cancel at zero, add `onClose`. Wrap only countdown text in `GetBuilder(id: 'flash_timer')`. Template: `happy_hour_controller.dart:266-288`.
- [ ] **1.4 Shared HTTP client** — `lib/api/api_client.dart:141,173,255` (+ delete)
  - `static final http.Client _client = http.Client();` → `_client.get/post/put/delete`. Add timeout to multipart `request.send()` (~:248). Consider 20–25s timeout instead of 40s.
- [ ] **1.5 Unblock splash → home**
  - `lib/helper/splash_route_helper.dart:88` — don't `await getFavouriteList()` before `Get.offNamed`. Same in `splash_controller.dart:241` (`_mainConfigRouting`).
  - `lib/features/splash/screens/splash_screen.dart:58-61` & `:69-71` — config fetched twice; keep one call. Guard `handleInitialTopicSubscription()` (`splash_repository.dart:330`) with a once flag.
  - `splash_screen.dart:75-78` — move `initSharedData()`/address parsing from `build()` to `initState`.
  - `lib/features/home/screens/home_screen.dart:122` — don't `await getUserInfo()` before `getModules()` (:134).
  - `home_screen.dart:125,127` — `getLastOrders` called twice; `:97,:100` `getBrandList` twice.
- [ ] **1.6 Parallel startup** — `lib/main.dart:64-92`
  - Run `Firebase.initializeApp` and `di.init()` concurrently; move `NotificationHelper.initialize` + `onBackgroundMessage` to post-frame.
  - `lib/helper/language_loader.dart:75-81` — load active+fallback language with `Future.wait`. Decide if es/bn languages are needed (`app_constants.dart:549-550`).
- [ ] **1.7 Release build config** — `android/app/build.gradle.kts:53`, `AndroidManifest.xml:36`
  - Sign release with `signingConfigs.getByName("release")` (currently debug key!).
  - `isMinifyEnabled = true`, `isShrinkResources = true` + proguard rules (Firebase/Facebook/Maps).
  - Remove `android:extractNativeLibs="true"`.
  - Move toolchain from Flutter master `3.51.0-0.1.pre` to stable.

---

## Phase 2 — Scrolling & rebuild smoothness (~3–5 days)

- [ ] **2.1 Virtualize home "Explore stores"** — `lib/features/dashboard/widgets/explore_restaurant_section.dart:131-176`
  - Replace `SliverToBoxAdapter` → `PaginatedListView` → `Column` → shrinkWrap `ListView` with `SliverList.builder` + `ValueKey(store.id)`; paginate from scroll controller; `GetBuilder(id: 'explore_stores')`. Template: `category_item_screen.dart:288-296`.
- [ ] **2.2 Virtualize search results** — `lib/features/search/screens/section/search_result_section.dart:199,231,272,341,~304,697`
  - `CustomScrollView` + `SliverList.builder` instead of `SingleChildScrollView` + `Column(List.generate)`.
- [ ] **2.3 Sliver version of PaginatedListView** — `lib/common/widgets/paginated_list_view.dart`
  - Add `PaginatedSliverList`; cache `isDesktop` in `didChangeDependencies` (not per scroll tick, :48); don't rebuild `_offsetList` in `build` (:88-94). Migrate mobile users (17 files: `all_stores_screen.dart:202`, `store_item_search_screen.dart:115`, …).
- [ ] **2.4 Scroll-driven setState → ValueNotifier**
  - `main_screen.dart:113-120` (`_isSearchPinned` passed into all module screens; reduce `findRenderObject`/`localToGlobal` per frame).
  - `dashboard_screen.dart:109-118` (nav bar visibility) + use `MediaQuery.viewInsetsOf` (:239).
  - `store_screen.dart:231` (`_showBackToTop`).
- [ ] **2.5 Scoped `update()` ids** — start with StoreController (59 bare updates), ItemController (61)
  - Per-section ids for `features/dashboard/modules/*` (e.g. `food_module_screen.dart` ~173,208,225,237) and the 32 `GetBuilder<StoreController>` in dashboard/home.
  - `store_screen.dart:631-649` — scope the 3 nested builders; move `setCategoryList()` (:640) out of `build`.
- [ ] **2.6 Remove saveLayer Opacity on scroll paths**
  - `store_screen.dart:524,559,567,584` — opaque cover + `ColoredBox` overlay with alpha; title via text color alpha.
  - `dashboard/widgets/common_widget/store_card.dart:50` — static `Opacity(.88)` → `Image(opacity:)` / overlay.
  - `common/widgets/item_new_bottom_sheet.dart:569-722` — 6 scroll-linked Opacity → color alpha / `FadeTransition` on `ValueNotifier`.
- [ ] **2.7 Stop perpetual animations**
  - `dashboard_screen.dart:698` (`_JumpingPromo`), `ai_chat_bot_floating_button_widget.dart:53`, `main_screen.dart:509` — `forward()` + delayed re-trigger guarded by `mounted && TickerMode`.
  - `food_module_home_controller.dart:24` hint timer — pause on app background / covered route; `update(['hint'])`.
  - Shimmer: one `Shimmer` per section skeleton, not per tile (e.g. `home/widgets/views/category_view.dart:354`).
  - Delete dead `lib/common/widgets/animated_search_hint_text.dart`.
- [ ] **2.8 Off-main-thread JSON** — `lib/api/api_client.dart:300`
  - `compute(jsonDecode, body)` above `JsonParseHelper.isolateThresholdBytes` (non-web). Extend `rawBody` path to store lists, popular/latest/recommended, config. Remove `Get.find<SplashController>()` from `ItemModel.fromJson` so it can move off-isolate.
- [ ] **2.9 Card build() cost**
  - `featured_store_card.dart:33-34,367` — `Map<int,String>` for category names in CategoryController.
  - `card_design/item_card.dart:112,166,172,182` — precompute availability/price.
  - `helper/date_converter.dart` — `static final DateFormat` instances.
  - `RepaintBoundary` around autoplay carousels (`banner_view.dart`, `middle_section_banner_view.dart`, `navbar_promo_banner.dart`).
  - `ValueKey(id)` on paginated cards; `itemExtent`/`prototypeItem` on fixed-height lists.
- [ ] **2.10 Leaked ScrollControllers in build()** — `popular_item_view.dart:44`, `top_offers_near_me.dart:37`, `new_on_mart_view.dart:55`, `views/category_view.dart:20,154,260`, `order_view_widget.dart:25` — remove unused ones / make Stateful + dispose.

---

## Phase 3 — Images & network polish (~1–2 days)

- [ ] **3.1 Fix 100×100 decode fallback** — `lib/common/widgets/custom_image.dart:27-28`
  - Pass only one axis when sizes are missing (keeps aspect ratio); banners pass `cacheWidth: ImageCacheHelper.widthPixels(context, double.infinity)`. Affected: `banner_view.dart:102`, `brands_view_widget.dart:47`, `category_view.dart:58`, `flash_sale_card_widget.dart:112`, `preference_screen.dart:74`, …
- [ ] **3.2 Store cover** — `store_screen.dart:2128` `Image.network` → `CustomImage` with cacheWidth; same for `item_info_section.dart:163`.
- [ ] **3.3 Banner reload flicker** — `banner_controller.dart:83` keep old list until new arrives (no shimmer flash).
- [ ] **3.4 Image cache cap** — `PaintingBinding.instance.imageCache.maximumSizeBytes = 80 << 20;` precache logo + first banner.
- [ ] **3.5 Fewer simultaneous home requests** — `home_screen.dart:85-133` (~22 parallel); move remaining modules to `loadCriticalModuleData` + `LazySliver`.
- [ ] **3.6 Skip redundant zone fetch** — `main_screen.dart:77-82` when saved address already has zone.
- [ ] **3.7 DI / DB minor** — `get_di.dart:346-818` construct repos inside `lazyPut` closures; `db_helper.dart:6-13` use `insertOnConflictUpdate`.
- [ ] **3.8 (optional) HTTP/2** — `cronet_http` (Android) / `cupertino_http` (iOS).
- [ ] **3.9 SVG bug** — `custom_asset_image_widget.dart:18` swaps width/height.

---

## Phase 4 — Native look & feel (~2–3 days)

- [ ] **4.1 Respect text scaling** — `main.dart:208`: `MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1, maxScaleFactor: 1.3)` (or `MediaQuery.withClampedTextScaling`); QA layouts at 1.3. Migrate hot `MediaQuery.of(context)` → `sizeOf`/`paddingOf` (153 sites).
- [ ] **4.2 Edge-to-edge Android** — remove global `SafeArea(bottom: isAndroid)` (`main.dart:209-210`); handle insets per screen (bottom nav, sticky CTAs, sheets); transparent nav bar.
- [ ] **4.3 Predictive back (Android)** — `customTransition` using `PredictiveBackPageTransitionsBuilder` on Android; `android:enableOnBackInvokedCallback="true"`; retest 16 `PopScope(canPop:false)` sites.
- [ ] **4.4 Platform scroll physics** — remove forced `BouncingScrollPhysics` (128 sites); use platform default / `AlwaysScrollableScrollPhysics` where refresh needs it.
- [ ] **4.5 Adaptive widgets** — `RefreshIndicator.adaptive` (21), `Switch.adaptive`, `CircularProgressIndicator.adaptive()`, `showAdaptiveDialog`, adaptive date picker (`store_registration_screen.dart:469,1144`).
- [ ] **4.6 Haptics** — `HapticFeedback.selectionClick()` on add-to-cart, quantity stepper, tab/module change; `lightImpact()` on favourite.
- [ ] **4.7 Theme** — `app_theme_builder.dart:35-62`: `splashFactory: isIOS ? NoSplash.splashFactory : InkRipple.splashFactory`; `appBarTheme.systemOverlayStyle`.
- [ ] **4.8 Status bar tint** — `home_status_bar_tint.dart:42-44` behavior vs comment mismatch under modals; decide intended behavior.
- [ ] **4.9 Native splash** — `flutter_native_splash` (logo + brand bg, `android_12:`), replacing white `launch_background.xml` / missing `values-v31`.

---

## Phase 5 — App size & dependencies (~1–2 days)

- [ ] **5.1 GIFs (~7 MB)** — `ongoing_animation.gif` (2.09 MB), `processing.gif` (1.72 MB), `congratulation_dark/light.gif` (~1.9 MB), `rider/car_animate.gif` (494 KB); duplicate `taxi_completed.gif` == `rider/ride_success.gif`. Convert to Lottie / animated WebP; meanwhile add `cacheWidth` to their `Image.asset` calls (`order_banner_view_widget.dart:29,59`, `order_details_status.dart:220`, `order_successful_screen.dart:193`, `congratulation_dialogue.dart:29`).
- [ ] **5.2 PNG → WebP** — `spanish.png` (218 KB), `flash_sell_bg.png` (339 KB), other large PNGs in `assets/image` (14 MB total).
- [ ] **5.3 Remove unused deps** — `syncfusion_flutter_datepicker` (0 uses), `open_file` (0 uses).
- [ ] **5.4 Consolidate duplicates** — one YouTube player (`youtube_player_iframe`), one carousel (`carousel_slider` vs `card_swiper`), drop `loading_animation_widget` (1 use), `chewie` (1 use), one bottom-sheet pkg; evaluate `location` vs `geolocator` (keep GPS-enable prompt); `universal_html` → `package:web`.
- [ ] **5.5 ABI / AAB** — ship AAB or `abiFilters arm64-v8a, armeabi-v7a`.

---

## Results

| Metric | Baseline | After P1 | After P2 | After P3–5 |
|---|---|---|---|---|
| Cold start → first frame (Android) | | | | |
| Splash → interactive home (logged in) | | | | |
| Home scroll worst frame / jank % | | | | |
| Search results scroll (3 pages) | | | | |
| Store screen scroll | | | | |
| Release APK size | | | | |

## Log

- 2026-11-19 — Audit completed, plan created.
