import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/core/theme/app_bill_template.dart';
import 'package:smart_khata/features/settings/domain/settings_repository.dart';

/// Holds the active shareable bill template style and persists changes to
/// `app_settings` (`bill_template_style`).
class BillStyleCubit extends Cubit<BillTemplateStyle> {
  BillStyleCubit({
    required this._settings,
    BillTemplateStyle initialStyle = BillTemplateStyle.executive,
  }) : super(initialStyle);

  final SettingsRepository _settings;

  Future<void> setBillStyle(BillTemplateStyle style) async {
    if (style == state) return;
    emit(style);
    unawaited(_settings.saveBillTemplateCode(AppBillTemplates.codeOf(style)));
  }
}
