import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:sixam_mart/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart/features/cart/controllers/cart_controller.dart';
import 'package:sixam_mart/features/dashboard/widgets/home_status_bar_tint.dart';
import 'package:sixam_mart/features/pro/controllers/pro_controller.dart';
import 'package:sixam_mart/features/language/controllers/language_controller.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/common/controllers/theme_controller.dart';
import 'package:sixam_mart/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart/helper/address_helper.dart';
import 'package:sixam_mart/helper/app_scroll_behavior.dart';
import 'package:sixam_mart/helper/auth_helper.dart';
import 'package:sixam_mart/helper/keyboard_dismiss_route_observer.dart';
import 'package:sixam_mart/helper/language_loader.dart';
import 'package:sixam_mart/helper/link_converter_helper.dart';
import 'package:sixam_mart/helper/notification_helper.dart';
import 'package:sixam_mart/helper/responsive_helper.dart';
import 'package:sixam_mart/helper/route_helper.dart';
import 'package:sixam_mart/theme/dark_theme.dart';
import 'package:sixam_mart/theme/light_theme.dart';
import 'package:sixam_mart/util/app_constants.dart';
import 'package:sixam_mart/util/messages.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/features/home/widgets/cookies_view.dart';
import 'helper/get_di.dart' as di;
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'package:sixam_mart/helper/launch_cover.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  LaunchCover.hold(WidgetsFlutterBinding.ensureInitialized());

  if (kIsWeb) {
    usePathUrlStrategy();
  }
  /*///Pass all uncaught "fatal" errors from the framework to Crashlytics
  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };


  ///Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };*/

  // Firebase and DI are independent (DI registers lazily and never touches
  // Firebase), so start both and wait once instead of back to back.
  final Future<FirebaseApp> firebaseInit;
  if(GetPlatform.isWeb){
    firebaseInit = Firebase.initializeApp(options: const FirebaseOptions(
        apiKey: "AIzaSyBMEqWRV6IufIK8vGwa92gd7Ml9BQnbhPQ",
        authDomain: "maksab-production-c93fb.firebaseapp.com",
        projectId: "maksab-production-c93fb",
        storageBucket: "maksab-production-c93fb.firebasestorage.app",
        messagingSenderId: "1091888758486",
        appId: "1:1091888758486:web:9284cba638c5a8c35b9377"
    ));
  } else if(GetPlatform.isAndroid) {
    firebaseInit = Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyBMEqWRV6IufIK8vGwa92gd7Ml9BQnbhPQ",
        appId: "1:1091888758486:android:9284cba638c5a8c35b9377",
        messagingSenderId: "1091888758486",
        projectId: "maksab-production-c93fb",
        storageBucket: "maksab-production-c93fb.firebasestorage.app",
      ),
    );
  } else {
    firebaseInit = Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyAlC7ZR0HFyqfLFFsVrUS_qlvODqX_bVus",
        appId: "1:1091888758486:ios:ca4c1ac31f28e0025b9377",
        messagingSenderId: "1091888758486",
        projectId: "maksab-production-c93fb",
        storageBucket: "maksab-production-c93fb.firebasestorage.app",
        iosBundleId: "om.thawani.user",
      ),
    );
  }

  final Future<Map<String, Map<String, String>>> diInit = di.init();
  await firebaseInit;
  Map<String, Map<String, String>> languages = await diInit;

  NotificationBodyModel? body;
  try {
    if (GetPlatform.isMobile) {
      final RemoteMessage? remoteMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (remoteMessage != null) {
        body = NotificationHelper.convertNotification(remoteMessage.data);
      }
      await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
      FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);
    }
  }catch(_) {}

  if (ResponsiveHelper.isWeb()) {
    await FacebookAuth.instance.webAndDesktopInitialize(
      appId: "380903914182154",
      cookie: true,
      xfbml: true,
      version: "v15.0",
    );
  }

  runApp(MyApp(languages: languages, body: body));
}

class MyApp extends StatefulWidget {
  final Map<String, Map<String, String>>? languages;
  final NotificationBodyModel? body;
  const MyApp({super.key, required this.languages, required this.body});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late AppLinks _appLinks;
  String? deeplinkRoute;
  String? _initialRoute;

  @override
  void initState() {
    super.initState();

    if(!GetPlatform.isWeb) {
      _initAppLinks();
    }

    _route();

    _initialRoute = GetPlatform.isWeb ? RouteHelper.getInitialRoute() : RouteHelper.getSplashRoute(widget.body, deeplinkRoute);

    WidgetsBinding.instance.addPostFrameCallback((_) => LanguageLoader.loadRemaining());
  }

  void _initAppLinks() async {
    _appLinks = AppLinks();

    // Listen for any subsequent incoming links
    _appLinks.uriLinkStream.listen((Uri? uri) {
      if (uri != null) {
        if (kDebugMode) {
          print('=======Received URI: $uri and previous deeplinkRoute: ${Get.find<SplashController>().deeplinkRoute}');
        }
        LinkConverter.convertDeepLink(uri);
      }
    }, onError: (err) {
      if (kDebugMode) {
        print('catch Error in initAppLinksStream: $err');
      }
    });
  }

  void _route() async {
    if(GetPlatform.isWeb) {
       Get.find<SplashController>().initSharedData();
      if(AddressHelper.getUserAddressFromSharedPref() != null && AddressHelper.getUserAddressFromSharedPref()!.zoneIds == null) {
        Get.find<AuthController>().clearSharedAddress();
      }

      if(!AuthHelper.isLoggedIn() && !AuthHelper.isGuestLoggedIn()) {
        await Get.find<AuthController>().guestLogin();
      }

      if((AuthHelper.isLoggedIn() || AuthHelper.isGuestLoggedIn()) && Get.find<SplashController>().cacheModule != null) {
        Get.find<CartController>().getAllCarts();
      }

      Get.find<SplashController>().getConfigData(loadLandingData: (GetPlatform.isWeb && AddressHelper.getUserAddressFromSharedPref() == null), fromMainFunction: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(builder: (themeController) {
      return GetBuilder<LocalizationController>(builder: (localizeController) {
        // Only the web "config not loaded yet" gate depends on SplashController
        // here; the filter stops its many update() calls rebuilding the app root.
        return GetBuilder<SplashController>(filter: (c) => GetPlatform.isWeb && c.configModel == null, builder: (splashController) {
          return (GetPlatform.isWeb && splashController.configModel == null) ? const SizedBox() : GetMaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            navigatorKey: Get.key,
            scrollBehavior: const AppScrollBehavior(),
            theme: themeController.darkTheme ? dark() : light(),
            locale: localizeController.locale,
            translations: Messages(languages: widget.languages),
            fallbackLocale: Locale(AppConstants.languages[0].languageCode!, AppConstants.languages[0].countryCode),
            initialRoute: _initialRoute,
            getPages: RouteHelper.routes,
            navigatorObservers: [KeyboardDismissRouteObserver()],
            routingCallback: (routing) {
              HomeStatusBarTint.modalOpen.value = routing != null && ((routing.isBottomSheet ?? false) || (routing.isDialog ?? false));
              if (routing == null || (routing.isBottomSheet ?? false) || (routing.isDialog ?? false)) return;
              if (Get.isRegistered<ProController>()) {
                Get.find<ProController>().maybeShowRenewOnRoute(routing.current);
              }
            },
            // Platform-native page transitions at native speed: Cupertino slide
            // (with edge swipe-back) on iOS, the platform default on Android.
            defaultTransition: GetPlatform.isWeb ? Transition.fadeIn : GetPlatform.isIOS ? Transition.cupertino : Transition.native,
            transitionDuration: const Duration(milliseconds: 300),
            builder: (BuildContext context, widget) {
              return MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1)), child: Material(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: SafeArea(
                  top: false, bottom: GetPlatform.isAndroid,
                  child: Stack(children: [
                    widget!,

                    GetBuilder<SplashController>(builder: (splashController){
                      if(!splashController.savedCookiesData && !splashController.getAcceptCookiesStatus(splashController.configModel != null ? splashController.configModel!.cookiesText! : '')){
                        return ResponsiveHelper.isWeb() ? const Align(alignment: Alignment.bottomCenter, child: CookiesView()) : const SizedBox();
                      }else{
                        return const SizedBox();
                      }
                    }),

                    // Keeps the home dashboard status-bar tint stable above modal
                    // barriers (bottom sheets / dialogs). Inert unless the home tab
                    // is the visible, uncovered page.
                    const HomeStatusBarTintOverlay(),
                  ]),
                ),
              ));
            },
          );
        });
      });
    });
  }
}

