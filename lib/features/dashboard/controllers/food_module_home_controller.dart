import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:sixam_mart/features/category/controllers/category_controller.dart';
import 'package:sixam_mart/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart/util/app_constants.dart';

class FoodModuleController extends GetxController {
  final String searchTitle;
  FoodModuleController({this.searchTitle = 'Search for'});

  // How long each word stays before the next one rolls up into view.
  static const Duration _wordChangeDuration = Duration(milliseconds: 2500);

  Timer? _wordChangeTimer;
  AppLifecycleListener? _lifecycle;
  int _wordIndex = 0;
  String _currentWord = '';
  String get currentWord => _currentWord;

  @override
  void onInit() {
    super.onInit();
    _updateCurrentWord();
    _startWordTimer();
    // No point rotating the hint while the app is in the background.
    _lifecycle = AppLifecycleListener(onHide: _stopWordTimer, onShow: _startWordTimer);
  }

  void _startWordTimer() {
    _wordChangeTimer?.cancel();
    _wordChangeTimer = Timer.periodic(_wordChangeDuration, (_) {
      _wordIndex++;
      _updateCurrentWord();
    });
  }

  void _stopWordTimer() {
    _wordChangeTimer?.cancel();
    _wordChangeTimer = null;
  }

  // Words shown after "Search for": on Home (no module selected) the available
  // module names; inside a module the active module's categories — falling back
  // to the module name until categories are loaded.
  List<String> _buildWords() {
    final SplashController splash = Get.find<SplashController>();
    final bool isGlobal = splash.selectedModuleIndex == 0;

    if(isGlobal) {
      final modules = splash.moduleList?.where((module)=> module.moduleType == AppConstants.grocery || module.moduleType == AppConstants.pharmacy || module.moduleType == AppConstants.ecommerce || module.moduleType == AppConstants.food) ?? [];
      return modules
          .map((module) => module.moduleName ?? '')
          .where((String name) => name.trim().isNotEmpty)
          .toList();
    }

    final categories = Get.find<CategoryController>().categoryList ?? [];
    final List<String> categoryNames = categories
        .map((category) => category.name ?? '')
        .where((String name) => name.trim().isNotEmpty)
        .toList();
    if(categoryNames.isNotEmpty) {
      return categoryNames;
    }

    final String? moduleName = splash.module?.moduleName;
    return (moduleName != null && moduleName.trim().isNotEmpty) ? <String>[moduleName] : <String>[];
  }

  void _updateCurrentWord() {
    final List<String> words = _buildWords();
    final String next = words.isEmpty ? '' : words[_wordIndex % words.length];
    if(next != _currentWord) {
      _currentWord = next;
      update();
    }
  }

  @override
  void onClose() {
    _wordChangeTimer?.cancel();
    _lifecycle?.dispose();
    super.onClose();
  }
}
