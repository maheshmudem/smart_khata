import 'package:smart_khata/core/money/money.dart';

/// Builds and validates NPCI-compliant offline UPI payment URIs (`upi://pay`).
///
/// Amounts are formatted strictly from integer [Money.paise] so floating-point
/// rounding can never touch a customer's bill or payment request.
abstract final class UpiUriBuilder {
  /// Basic NPCI VPA format: `<handle>@<provider>` without spaces.
  static final RegExp _vpaPattern = RegExp(
    r'^[a-zA-Z0-9._-]{2,64}@[a-zA-Z0-9]{2,32}$',
  );

  /// Normalizes user-entered UPI ID text by trimming and lowercasing.
  static String normalizeVpa(String raw) => raw.trim().toLowerCase();

  /// Returns `true` when [raw] is empty (field is optional) or a valid VPA.
  static bool isValidOptionalVpa(String? raw) {
    final clean = normalizeVpa(raw ?? '');
    if (clean.isEmpty) return true;
    return _vpaPattern.hasMatch(clean);
  }

  /// Returns `true` when [raw] is a non-empty valid UPI VPA.
  static bool isValidVpa(String? raw) {
    final clean = normalizeVpa(raw ?? '');
    return clean.isNotEmpty && _vpaPattern.hasMatch(clean);
  }

  /// Formats integer paise as an exact decimal rupee string for NPCI `am=`.
  ///
  /// Whole rupees omit `.00` (`500`), while fractional paise always carry two
  /// digits (`2430.50`, `10.05`).
  static String formatAmountForUpi(Money amount) {
    final paise = amount.paise.abs();
    final rupees = paise ~/ 100;
    final rem = paise % 100;
    if (rem == 0) return '$rupees';
    return '$rupees.${rem.toString().padLeft(2, '0')}';
  }

  /// Builds an NPCI `upi://pay` deep link for QR encoding.
  ///
  /// Returns `null` if [vpa] is invalid. If [amount] is positive, `am` is
  /// included so GPay/PhonePe/Paytm pre-fill the exact amount.
  static String? build({
    required String? vpa,
    required String payeeName,
    Money? amount,
    String? note,
    String? transactionRef,
  }) {
    final cleanVpa = normalizeVpa(vpa ?? '');
    if (!_vpaPattern.hasMatch(cleanVpa)) return null;

    final cleanName = payeeName.trim().isEmpty
        ? 'Smart Khata'
        : _fitEncodedBytes(
            payeeName.trim(),
            maxEncodedBytes: 48,
            fallback: 'Smart Khata',
          );
    final params = <String, String>{
      'pa': cleanVpa,
      'pn': cleanName,
      'cu': 'INR',
    };
    if (amount != null && amount.paise > 0) {
      params['am'] = formatAmountForUpi(amount);
    }
    if (transactionRef != null && transactionRef.trim().isNotEmpty) {
      params['tr'] = _fitEncodedBytes(
        transactionRef.trim(),
        maxEncodedBytes: 28,
        fallback: '',
      );
      if (params['tr']!.isEmpty) params.remove('tr');
    }
    if (note != null && note.trim().isNotEmpty) {
      final cleanNote = _fitEncodedBytes(
        note.trim(),
        maxEncodedBytes: 36,
        fallback: '',
      );
      if (cleanNote.isNotEmpty) {
        params['tn'] = cleanNote;
      }
    }
    final query = params.entries
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
        )
        .join('&');
    return 'upi://pay?$query';
  }

  /// Trims [input] on full Unicode rune boundaries so `Uri.encodeQueryComponent`
  /// stays strictly within [maxEncodedBytes] — preventing Telugu / multi-byte
  /// percent-encoding from ever exceeding QR Version 10 capacity (213 bytes).
  static String _fitEncodedBytes(
    String input, {
    required int maxEncodedBytes,
    required String fallback,
  }) {
    final collapsed = input.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return fallback;
    if (Uri.encodeQueryComponent(collapsed).length <= maxEncodedBytes) {
      return collapsed;
    }
    final buffer = StringBuffer();
    var encodedLen = 0;
    for (final rune in collapsed.runes) {
      final ch = String.fromCharCode(rune);
      final pieceLen = Uri.encodeQueryComponent(ch).length;
      if (encodedLen + pieceLen > maxEncodedBytes) break;
      buffer.write(ch);
      encodedLen += pieceLen;
    }
    final trimmed = buffer.toString().trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }
}
