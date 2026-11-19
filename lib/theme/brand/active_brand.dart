import 'package:sixam_mart/theme/brand/brand_config.dart';
import 'package:sixam_mart/theme/brand/brands/classic_brand.dart';
import 'package:sixam_mart/theme/brand/brands/maksab_brand.dart';

/// Picked at build time: `flutter run --dart-define=BRAND=classic`.
/// Unknown or missing ids fall back to Maksab.
const String _brandId = String.fromEnvironment('BRAND', defaultValue: MaksabBrand.id);
const bool _isClassic = _brandId == ClassicBrand.id;

/// The brand this build was compiled for. Adding a brand means adding one
/// branch per member here.
abstract final class ActiveBrand {
  static const String id = _isClassic ? ClassicBrand.id : MaksabBrand.id;
  static const String appName = _isClassic ? ClassicBrand.appName : MaksabBrand.appName;
  static const String fontFamily = _isClassic ? ClassicBrand.fontFamily : MaksabBrand.fontFamily;
  static const String logoAsset = _isClassic ? ClassicBrand.logoAsset : MaksabBrand.logoAsset;

  static const double radiusSmall = _isClassic ? ClassicBrand.radiusSmall : MaksabBrand.radiusSmall;
  static const double radiusMedium = _isClassic ? ClassicBrand.radiusMedium : MaksabBrand.radiusMedium;
  static const double radiusDefault = _isClassic ? ClassicBrand.radiusDefault : MaksabBrand.radiusDefault;
  static const double radiusLarge = _isClassic ? ClassicBrand.radiusLarge : MaksabBrand.radiusLarge;
  static const double radiusExtraLarge = _isClassic ? ClassicBrand.radiusExtraLarge : MaksabBrand.radiusExtraLarge;

  static const BrandPalette light = _isClassic ? ClassicBrand.light : MaksabBrand.light;
  static const BrandPalette dark = _isClassic ? ClassicBrand.dark : MaksabBrand.dark;
}
