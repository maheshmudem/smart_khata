import 'package:flutter/services.dart';

/// Outcome of an offline Android share handoff (ADR-012 / Invariant 13:
/// opening WhatsApp or the share sheet never proves delivery).
enum ShareOutcome {
  /// Native WhatsApp / WhatsApp Business share sheet was opened directly.
  whatsappOpened,

  /// Native Android system share sheet was opened.
  chooserOpened,

  /// Platform channel unavailable (e.g. headless test); copied text instead.
  copiedFallback,

  /// Share could not be started.
  unavailable,
}

/// Offline Android IPC bridge for sharing HD bill PNG images & formatted text
/// to WhatsApp / Android Share Sheet, saving bill proofs to `Pictures/SmartKhata`,
/// and opening the Android dialer (`ACTION_DIAL`) — zero network permissions.
abstract final class PlatformShareService {
  static const MethodChannel _channel = MethodChannel(
    'com.maheshmudem.smartkhata/share',
  );

  /// Shares a PNG bill/statement image with optional structured caption text.
  ///
  /// When [preferWhatsApp] is true, targets WhatsApp (or WhatsApp Business)
  /// directly and gracefully falls back to the Android Share Sheet if WhatsApp
  /// is not installed.
  static Future<ShareOutcome> shareImage({
    required Uint8List pngBytes,
    required String fileName,
    String text = '',
    String? phone,
    bool preferWhatsApp = false,
  }) async {
    try {
      final res = await _channel.invokeMethod<String>('shareImage', {
        'bytes': pngBytes,
        'fileName': fileName,
        'text': text,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        'preferWhatsApp': preferWhatsApp,
      });
      return _parseOutcome(res);
    } on MissingPluginException {
      if (text.trim().isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: text));
        return ShareOutcome.copiedFallback;
      }
      return ShareOutcome.unavailable;
    } on PlatformException {
      return ShareOutcome.unavailable;
    }
  }

  /// Shares plain text directly to WhatsApp or the Android Share Sheet.
  static Future<ShareOutcome> shareText({
    required String text,
    String? phone,
    bool preferWhatsApp = false,
  }) async {
    try {
      final res = await _channel.invokeMethod<String>('shareText', {
        'text': text,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        'preferWhatsApp': preferWhatsApp,
      });
      return _parseOutcome(res);
    } on MissingPluginException {
      await Clipboard.setData(ClipboardData(text: text));
      return ShareOutcome.copiedFallback;
    } on PlatformException {
      return ShareOutcome.unavailable;
    }
  }

  /// Saves a rendered PNG bill image into the device's `Pictures/SmartKhata`
  /// folder via `MediaStore` (zero runtime storage permissions on API 29+).
  static Future<bool> saveImageToGallery({
    required Uint8List pngBytes,
    required String fileName,
  }) async {
    try {
      final saved = await _channel.invokeMethod<bool>('saveImage', {
        'bytes': pngBytes,
        'fileName': fileName,
      });
      return saved ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Shares an arbitrary offline file (such as `.skbak` backup or `.csv`
  /// accountant register) via Android `FileProvider`.
  static Future<ShareOutcome> shareFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String text = '',
    String? phone,
    bool preferWhatsApp = false,
  }) async {
    try {
      final res = await _channel.invokeMethod<String>('shareFile', {
        'bytes': bytes,
        'fileName': fileName,
        'mimeType': mimeType,
        'text': text,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        'preferWhatsApp': preferWhatsApp,
      });
      return _parseOutcome(res);
    } on MissingPluginException {
      return ShareOutcome.unavailable;
    } on PlatformException {
      return ShareOutcome.unavailable;
    }
  }

  /// Saves a backup or CSV file into the device's `Downloads/SmartKhata`
  /// folder via `MediaStore.Downloads` (zero storage permissions on API 29+).
  static Future<bool> saveDownloadFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    try {
      final saved = await _channel.invokeMethod<bool>('saveDownloadFile', {
        'bytes': bytes,
        'fileName': fileName,
        'mimeType': mimeType,
      });
      return saved ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens Android's Storage Access Framework document picker and stages the
  /// chosen backup file into app-private cache, returning its path or `null`.
  static Future<String?> pickBackupFile() async {
    try {
      return await _channel.invokeMethod<String>('pickBackupFile');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Opens the native Android phone dialer pre-filled with [phone]
  /// (`Intent.ACTION_DIAL`, zero `CALL_PHONE` permission).
  static Future<bool> dialPhone(String phone) async {
    final cleaned = phone.trim();
    if (cleaned.isEmpty) return false;
    try {
      final opened = await _channel.invokeMethod<bool>('dialPhone', {
        'phone': cleaned,
      });
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static ShareOutcome _parseOutcome(String? raw) => switch (raw) {
    'whatsapp' => ShareOutcome.whatsappOpened,
    'chooser' => ShareOutcome.chooserOpened,
    _ => ShareOutcome.unavailable,
  };
}
