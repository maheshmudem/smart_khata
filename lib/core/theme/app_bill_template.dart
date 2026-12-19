/// Visual template style for shareable digital bills and payment proofs.
enum BillTemplateStyle {
  /// Warm ivory Kirana counter thermal slip with serrated edges & rubber stamp.
  thermal,

  /// Modern Ocean Sapphire business invoice card with crisp balance table.
  executive,

  /// Stitched royal Ledger Navy & gold Bahi-Khata heritage proof card.
  heritage,
}

/// Codecs for persisting [BillTemplateStyle] in `app_settings`.
abstract final class AppBillTemplates {
  static String codeOf(BillTemplateStyle style) => switch (style) {
    BillTemplateStyle.thermal => 'thermal',
    BillTemplateStyle.executive => 'executive',
    BillTemplateStyle.heritage => 'heritage',
  };

  static BillTemplateStyle fromCode(String? code) => switch (code) {
    'thermal' => BillTemplateStyle.thermal,
    'heritage' => BillTemplateStyle.heritage,
    _ => BillTemplateStyle.executive,
  };
}
