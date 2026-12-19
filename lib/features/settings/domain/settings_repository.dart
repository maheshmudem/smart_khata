import 'package:smart_khata/core/errors/result.dart';

/// Non-secret app preferences. Secrets (PIN, keys) never go through here.
abstract interface class SettingsRepository {
  /// The saved language code (`en` / `te`), or `null` if never chosen.
  Future<Result<String?>> readLocaleCode();

  Future<Result<void>> saveLocaleCode(String localeCode);

  /// Whether first-run setup has been finished on this device.
  Future<Result<bool>> isOnboardingComplete();

  Future<Result<void>> markOnboardingComplete();

  /// The saved appearance mode (`system` / `light` / `dark`), or `null`.
  Future<Result<String?>> readThemeModeCode();

  Future<Result<void>> saveThemeModeCode(String modeCode);

  /// The saved visual style (`normal` / `glass`), or `null` for default.
  Future<Result<String?>> readUiStyleCode();

  Future<Result<void>> saveUiStyleCode(String styleCode);

  /// The saved background theme preset code (`studio`..`titanium`), or `null`.
  Future<Result<String?>> readBgThemeCode();

  Future<Result<void>> saveBgThemeCode(String bgThemeCode);

  /// The saved digital bill template (`thermal` / `executive` / `heritage`).
  Future<Result<String?>> readBillTemplateCode();

  Future<Result<void>> saveBillTemplateCode(String templateCode);

  /// Optional public Shop UPI VPA (e.g. `srilakshmikiran@upi`) for offline QR.
  Future<Result<String?>> readShopUpiId();

  Future<Result<void>> saveShopUpiId(String? upiId);
}
