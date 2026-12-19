import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/qr/upi_uri.dart';
import 'package:smart_khata/features/settings/domain/settings_repository.dart';

/// Holds the shop's optional public UPI VPA (`app_settings.shop_upi_id`) so
/// Counter QR Standee, Digital Bills, and Account Statements react immediately
/// when the shopkeeper updates or seeds their UPI ID.
class ShopUpiCubit extends Cubit<String?> {
  ShopUpiCubit({
    required this._settings,
    String? initialUpiId,
  }) : super(_clean(initialUpiId));

  final SettingsRepository _settings;

  static String? _clean(String? raw) {
    final normalized = UpiUriBuilder.normalizeVpa(raw ?? '');
    return normalized.isEmpty ? null : normalized;
  }

  Future<void> setUpiId(String? raw) async {
    final next = _clean(raw);
    if (next == state) return;
    emit(next);
    unawaited(_settings.saveShopUpiId(next));
  }

  Future<void> reload() async {
    final res = await _settings.readShopUpiId();
    emit(_clean(res.valueOrNull));
  }
}
