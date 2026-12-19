import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:smart_khata/core/qr/qr_matrix.dart';

/// High-contrast offline QR code widget painted cleanly onto a solid white
/// quiet-zone card so GPay, PhonePe, and Paytm cameras lock on immediately even
/// when the app is in Dark Mode or Liquid Glass mode.
///
/// Caches encoded [QrMatrix] grids in a bounded LRU map so scrolling,
/// animations, and keyboard frames never re-run Reed-Solomon encoding.
class QrCodeBox extends StatelessWidget {
  const QrCodeBox({
    required this.data,
    super.key,
    this.size = 180,
    this.padding = 12,
    this.borderRadius = 14,
    this.foregroundColor = const Color(0xFF0B1220),
    this.backgroundColor = Colors.white,
    this.borderColor = const Color(0xFFE1E8F2),
  });

  static const int _maxCacheEntries = 24;
  static final LinkedHashMap<String, QrMatrix> _cache =
      LinkedHashMap<String, QrMatrix>();

  static QrMatrix _matrixFor(String payload) {
    final hit = _cache.remove(payload);
    if (hit != null) {
      _cache[payload] = hit;
      return hit;
    }
    final encoded = QrMatrix.encode(payload);
    _cache[payload] = encoded;
    if (_cache.length > _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    return encoded;
  }

  final String data;
  final double size;
  final double padding;
  final double borderRadius;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final matrix = _matrixFor(data);
    return RepaintBoundary(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: borderColor),
        ),
        child: CustomPaint(
          painter: _QrMatrixPainter(
            data: data,
            matrix: matrix,
            foregroundColor: foregroundColor,
          ),
          size: Size.square(size - padding * 2),
        ),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  const _QrMatrixPainter({
    required this.data,
    required this.matrix,
    required this.foregroundColor,
  });

  final String data;
  final QrMatrix matrix;
  final Color foregroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    // 2-module internal quiet margin on top of container padding ensures a
    // full >= 4-module white border around every QR version.
    const quiet = 2;
    final total = matrix.size + quiet * 2;
    final cell = size.width / total;
    final paint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var r = 0; r < matrix.size; r++) {
      for (var c = 0; c < matrix.size; c++) {
        if (!matrix.isDark(r, c)) continue;
        final left = (c + quiet) * cell;
        final top = (r + quiet) * cell;
        // Tiny overlap (0.25 px) avoids hairline subpixel seams on 3x PNG export.
        canvas.drawRect(
          Rect.fromLTWH(left, top, cell + 0.25, cell + 0.25),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.data != data ||
      oldDelegate.foregroundColor != foregroundColor;
}
