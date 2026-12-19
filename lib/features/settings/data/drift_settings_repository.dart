import 'package:smart_khata/core/database/daos/settings_dao.dart';
import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/errors/failure_mapper.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/logging/app_logger.dart';
import 'package:smart_khata/features/settings/domain/settings_repository.dart';

/// [SettingsRepository] stored in the `app_settings` table.
final class DriftSettingsRepository implements SettingsRepository {
  const DriftSettingsRepository({
    required this._dao,
    required this._clock,
    required this._logger,
  });

  static const String localeKey = 'locale_code';
  static const String onboardingCompleteKey = 'onboarding_complete';
  static const String themeModeKey = 'theme_mode';
  static const String uiStyleKey = 'ui_style';
  static const String bgThemeKey = 'bg_theme';
  static const String billTemplateKey = 'bill_template_style';
  static const String shopUpiIdKey = 'shop_upi_id';

  final SettingsDao _dao;
  final Clock _clock;
  final AppLogger _logger;

  @override
  Future<Result<String?>> readLocaleCode() => guard(
    () => _dao.read(localeKey),
    logger: _logger,
    operation: 'settings.readLocale',
  );

  @override
  Future<Result<void>> saveLocaleCode(String localeCode) => guard(
    () => _dao.write(localeKey, localeCode, now: _clock.nowUtc()),
    logger: _logger,
    operation: 'settings.saveLocale',
  );

  @override
  Future<Result<bool>> isOnboardingComplete() => guard(
    () async => await _dao.read(onboardingCompleteKey) == 'true',
    logger: _logger,
    operation: 'settings.readOnboarding',
  );

  @override
  Future<Result<void>> markOnboardingComplete() => guard(
    () => _dao.write(onboardingCompleteKey, 'true', now: _clock.nowUtc()),
    logger: _logger,
    operation: 'settings.saveOnboarding',
  );

  @override
  Future<Result<String?>> readThemeModeCode() => guard(
    () => _dao.read(themeModeKey),
    logger: _logger,
    operation: 'settings.readThemeMode',
  );

  @override
  Future<Result<void>> saveThemeModeCode(String modeCode) => guard(
    () => _dao.write(themeModeKey, modeCode, now: _clock.nowUtc()),
    logger: _logger,
    operation: 'settings.saveThemeMode',
  );

  @override
  Future<Result<String?>> readUiStyleCode() => guard(
    () => _dao.read(uiStyleKey),
    logger: _logger,
    operation: 'settings.readUiStyle',
  );

  @override
  Future<Result<void>> saveUiStyleCode(String styleCode) => guard(
    () => _dao.write(uiStyleKey, styleCode, now: _clock.nowUtc()),
    logger: _logger,
    operation: 'settings.saveUiStyle',
  );

  @override
  Future<Result<String?>> readBgThemeCode() => guard(
    () => _dao.read(bgThemeKey),
    logger: _logger,
    operation: 'settings.readBgTheme',
  );

  @override
  Future<Result<void>> saveBgThemeCode(String bgThemeCode) => guard(
    () => _dao.write(bgThemeKey, bgThemeCode, now: _clock.nowUtc()),
    logger: _logger,
    operation: 'settings.saveBgTheme',
  );

  @override
  Future<Result<String?>> readBillTemplateCode() => guard(
    () => _dao.read(billTemplateKey),
    logger: _logger,
    operation: 'settings.readBillTemplate',
  );

  @override
  Future<Result<void>> saveBillTemplateCode(String templateCode) => guard(
    () => _dao.write(billTemplateKey, templateCode, now: _clock.nowUtc()),
    logger: _logger,
    operation: 'settings.saveBillTemplate',
  );

  @override
  Future<Result<String?>> readShopUpiId() => guard(
    () async {
      final raw = await _dao.read(shopUpiIdKey);
      if (raw == null || raw.trim().isEmpty) return null;
      return raw.trim();
    },
    logger: _logger,
    operation: 'settings.readShopUpiId',
  );

  @override
  Future<Result<void>> saveShopUpiId(String? upiId) => guard(
    () => _dao.write(
      shopUpiIdKey,
      (upiId ?? '').trim().toLowerCase(),
      now: _clock.nowUtc(),
    ),
    logger: _logger,
    operation: 'settings.saveShopUpiId',
  );
}
