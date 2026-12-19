import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/ids/id_generator.dart';
import 'package:smart_khata/core/logging/app_logger.dart';
import 'package:smart_khata/features/settings/domain/settings_repository.dart';

/// A clock that returns a fixed instant until the test moves it.
class FakeClock implements Clock {
  FakeClock([DateTime? start])
    : now = start ?? DateTime.utc(2026, 11, 15, 6, 30);

  DateTime now;

  @override
  DateTime nowUtc() => now;
}

/// Predictable IDs that sort in creation order like UUID v7: `id-0001`, ...
class SequenceIdGenerator implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'id-${(++_next).toString().padLeft(4, '0')}';
}

/// Collects log records so tests can assert on them.
class RecordingLogger extends AppLogger {
  factory RecordingLogger() => RecordingLogger._([]);

  RecordingLogger._(this.records) : super(sink: records.add);

  final List<LogRecord> records;
}

/// Settings held in memory. Set [failWrites] to make every save fail.
class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository({
    this.localeCode,
    this.onboardingComplete = false,
    this.themeModeCode,
    this.uiStyleCode,
    this.bgThemeCode,
    this.billTemplateCode,
    this.shopUpiId,
  });

  String? localeCode;
  bool onboardingComplete;
  String? themeModeCode;
  String? uiStyleCode;
  String? bgThemeCode;
  String? billTemplateCode;
  String? shopUpiId;
  bool failWrites = false;

  @override
  Future<Result<String?>> readLocaleCode() async => Ok(localeCode);

  @override
  Future<Result<void>> saveLocaleCode(String localeCode) async {
    if (failWrites) return const Err(DatabaseFailure());
    this.localeCode = localeCode;
    return const Ok(null);
  }

  @override
  Future<Result<bool>> isOnboardingComplete() async => Ok(onboardingComplete);

  @override
  Future<Result<void>> markOnboardingComplete() async {
    if (failWrites) return const Err(DatabaseFailure());
    onboardingComplete = true;
    return const Ok(null);
  }

  @override
  Future<Result<String?>> readThemeModeCode() async => Ok(themeModeCode);

  @override
  Future<Result<void>> saveThemeModeCode(String modeCode) async {
    if (failWrites) return const Err(DatabaseFailure());
    themeModeCode = modeCode;
    return const Ok(null);
  }

  @override
  Future<Result<String?>> readUiStyleCode() async => Ok(uiStyleCode);

  @override
  Future<Result<void>> saveUiStyleCode(String styleCode) async {
    if (failWrites) return const Err(DatabaseFailure());
    uiStyleCode = styleCode;
    return const Ok(null);
  }

  @override
  Future<Result<String?>> readBgThemeCode() async => Ok(bgThemeCode);

  @override
  Future<Result<void>> saveBgThemeCode(String bgThemeCode) async {
    if (failWrites) return const Err(DatabaseFailure());
    this.bgThemeCode = bgThemeCode;
    return const Ok(null);
  }

  @override
  Future<Result<String?>> readBillTemplateCode() async => Ok(billTemplateCode);

  @override
  Future<Result<void>> saveBillTemplateCode(String templateCode) async {
    if (failWrites) return const Err(DatabaseFailure());
    billTemplateCode = templateCode;
    return const Ok(null);
  }

  @override
  Future<Result<String?>> readShopUpiId() async => Ok(shopUpiId);

  @override
  Future<Result<void>> saveShopUpiId(String? upiId) async {
    if (failWrites) return const Err(DatabaseFailure());
    final clean = (upiId ?? '').trim().toLowerCase();
    shopUpiId = clean.isEmpty ? null : clean;
    return const Ok(null);
  }
}
