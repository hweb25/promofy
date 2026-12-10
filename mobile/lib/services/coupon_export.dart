import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'coupon_wallet.dart';

/// Turns a coupon into a branded picture (and a PDF) the customer can keep
/// in their photos, print or send, and show at the business to be scanned.
class CouponExport {
  static const _w = 1080.0;
  static const _h = 1720.0;
  static const _ink = Color(0xFF111215);
  static const _grey = Color(0xFF6B7080);
  static const _blue = Color(0xFF111215);
  static const _blueDark = Color(0xFF0B0C0E);
  static const _blueLight = Color(0xFF2B2D33);

  /// PNG bytes of the coupon, 1080 × 1720.
  static Future<Uint8List> renderPng(SavedCoupon c) async {
    final results = await Future.wait([
      _assetImage('assets/images/promofy_symbol_white.png'),
      _networkImage(c.imageUrl),
      _networkImage(c.logoUrl),
    ]);
    final symbol = results[0];
    final photo = results[1];
    final logo = results[2];

    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, _w, _h));

    // Brand-blue background.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _w, _h),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(_w, _h),
          const [_blueLight, _blue, _blueDark],
          [0, 0.55, 1],
        ),
    );
    // Soft light circles for depth.
    canvas.drawCircle(const Offset(_w * 0.92, 120), 260, Paint()..color = Colors.white.withOpacity(0.07));
    canvas.drawCircle(const Offset(40, _h * 0.82), 300, Paint()..color = Colors.white.withOpacity(0.05));

    // Header: symbol + "Promofy".
    final word = _para('Promofy', size: 54, weight: FontWeight.w800, color: Colors.white, width: 600);
    const symSize = 66.0;
    final headerW = symSize + 18 + word.maxIntrinsicWidth;
    final hx = (_w - headerW) / 2;
    if (symbol != null) {
      _drawImage(canvas, symbol, Rect.fromLTWH(hx, 64, symSize, symSize), fit: BoxFit.contain);
    }
    canvas.drawParagraph(word, Offset(hx + symSize + 18, 64 + (symSize - word.height) / 2));

    // The ticket.
    const card = Rect.fromLTWH(60, 180, _w - 120, 1440);
    const perfY = 840.0;
    const notchR = 34.0;
    final ticket = Path.combine(
      PathOperation.difference,
      Path()..addRRect(RRect.fromRectAndRadius(card, const Radius.circular(52))),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(card.left, perfY), radius: notchR))
        ..addOval(Rect.fromCircle(center: Offset(card.right, perfY), radius: notchR)),
    );
    canvas.drawShadow(ticket, Colors.black, 18, false);
    canvas.drawPath(ticket, Paint()..color = Colors.white);

    // Photo (or a tinted panel) across the top of the ticket.
    const photoRect = Rect.fromLTWH(84, 204, _w - 168, 380);
    final photoRRect = RRect.fromRectAndRadius(photoRect, const Radius.circular(36));
    canvas.save();
    canvas.clipRRect(photoRRect);
    if (photo != null) {
      _drawImage(canvas, photo, photoRect);
      canvas.drawRect(
        photoRect,
        Paint()
          ..shader = ui.Gradient.linear(
            photoRect.topCenter,
            photoRect.bottomCenter,
            [Colors.black.withOpacity(0), Colors.black.withOpacity(0.55)],
            [0.45, 1],
          ),
      );
    } else {
      canvas.drawRect(
        photoRect,
        Paint()
          ..shader = ui.Gradient.linear(
            photoRect.topLeft,
            photoRect.bottomRight,
            const [Color(0xFFE6EEFF), Color(0xFFCFDDFF)],
          ),
      );
      if (symbol != null) {
        final tint = Paint()..colorFilter = const ColorFilter.mode(Color(0x332F6BFF), BlendMode.srcIn);
        canvas.saveLayer(photoRect, tint);
        _drawImage(canvas, symbol, Rect.fromCenter(center: photoRect.center, width: 220, height: 220),
            fit: BoxFit.contain);
        canvas.restore();
      }
    }
    canvas.restore();

    // Discount badge on the photo.
    final badgeText = _para(c.discountLabel, size: 64, weight: FontWeight.w800, color: Colors.white, width: 700);
    final badgeW = badgeText.maxIntrinsicWidth + 64;
    final badge = RRect.fromRectAndRadius(
      Rect.fromLTWH(photoRect.left + 28, photoRect.bottom - 28 - 104, badgeW, 104),
      const Radius.circular(30),
    );
    canvas.drawRRect(badge, Paint()..color = _blue);
    canvas.drawParagraph(badgeText, Offset(badge.left + 32, badge.top + (104 - badgeText.height) / 2));

    // Business + deal title.
    const logoSize = 76.0;
    var bx = 100.0;
    const by = 616.0;
    if (logo != null) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, logoSize, logoSize), const Radius.circular(22)));
      _drawImage(canvas, logo, Rect.fromLTWH(bx, by, logoSize, logoSize));
      canvas.restore();
      bx += logoSize + 22;
    } else {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(bx, by, logoSize, logoSize), const Radius.circular(22));
      canvas.drawRRect(r, Paint()..color = const Color(0xFFE6EEFF));
      final ini = _para(c.businessName.isEmpty ? 'P' : c.businessName[0].toUpperCase(),
          size: 38, weight: FontWeight.w800, color: _blue, width: logoSize, align: TextAlign.center);
      canvas.drawParagraph(ini, Offset(bx, by + (logoSize - ini.height) / 2));
      bx += logoSize + 22;
    }
    final biz = _para(c.businessName, size: 40, weight: FontWeight.w700, color: _ink, width: card.right - 40 - bx, maxLines: 1);
    canvas.drawParagraph(biz, Offset(bx, by + (logoSize - biz.height) / 2));
    final title = _para(c.title, size: 34, weight: FontWeight.w500, color: _grey, width: card.width - 80, maxLines: 2, height: 1.3);
    canvas.drawParagraph(title, const Offset(100, 712));

    // Perforation.
    final dash = Paint()
      ..color = const Color(0xFFD7DBE3)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var x = card.left + notchR + 24; x < card.right - notchR - 24; x += 30) {
      canvas.drawLine(Offset(x, perfY), Offset(x + 14, perfY), dash);
    }

    // QR — plain square modules so any scanner reads it, even on paper.
    const qrSize = 470.0;
    const qrTop = 878.0;
    final qr = QrPainter(
      data: c.qrData,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.M,
      gapless: true,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _ink),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: _ink),
    );
    canvas.save();
    canvas.translate((_w - qrSize) / 2, qrTop);
    qr.paint(canvas, const Size(qrSize, qrSize));
    canvas.restore();

    // Code, validity and how-to.
    final code = _para(_spaced(c.code), size: 60, weight: FontWeight.w800, color: _ink, width: card.width, align: TextAlign.center, letterSpacing: 8);
    canvas.drawParagraph(code, Offset(card.left, qrTop + qrSize + 22));
    final valid = _para(validUntilLabel(c.expiresAt), size: 30, weight: FontWeight.w600, color: _blue, width: card.width, align: TextAlign.center);
    canvas.drawParagraph(valid, Offset(card.left, qrTop + qrSize + 108));
    final how = _para('Muestra este código en caja: el negocio lo escanea y aplica tu descuento.',
        size: 27, color: _grey, width: card.width - 120, align: TextAlign.center, maxLines: 2, height: 1.35);
    canvas.drawParagraph(how, Offset(card.left + 60, qrTop + qrSize + 160));

    // Footer under the ticket.
    final foot = _para('Cupón personal · válido una sola vez', size: 26, weight: FontWeight.w500,
        color: Colors.white.withOpacity(0.85), width: _w, align: TextAlign.center);
    canvas.drawParagraph(foot, Offset(0, card.bottom + 34));

    final image = await rec.endRecording().toImage(_w.toInt(), _h.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  /// Saves the coupon picture to the phone's gallery (album "Promofy").
  /// Returns null on success, or a message in Spanish.
  static Future<String?> saveToGallery(SavedCoupon c) async {
    try {
      final png = await renderPng(c);
      if (!await Gal.hasPermission(toAlbum: true)) {
        if (!await Gal.requestPermission(toAlbum: true)) {
          return 'Permite el acceso a tus fotos para guardar el cupón.';
        }
      }
      await Gal.putImageBytes(png, album: 'Promofy', name: 'promofy-cupon-${c.code}');
      return null;
    } on GalException catch (e) {
      switch (e.type) {
        case GalExceptionType.permissionDenied:
          return 'Permite el acceso a tus fotos para guardar el cupón.';
        case GalExceptionType.notEnoughSpace:
          return 'No hay espacio suficiente en tu teléfono.';
        default:
          return 'No pudimos guardar la imagen.';
      }
    } catch (_) {
      return 'No pudimos guardar la imagen.';
    }
  }

  /// One-page PDF with the coupon, ready to save, print or send.
  static Future<File> buildPdf(SavedCoupon c) async {
    final png = await renderPng(c);
    final doc = pw.Document(title: 'Cupón Promofy ${c.code}', author: 'Promofy', creator: 'Promofy');
    final img = pw.MemoryImage(png);
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(28),
      build: (_) => pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain)),
    ));
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/Promofy-cupon-${c.code}.pdf');
    await file.writeAsBytes(await doc.save(), flush: true);
    return file;
  }

  /// Opens the share sheet with the PDF (save to Files/Drive, print, WhatsApp…).
  static Future<String?> sharePdf(SavedCoupon c, {Rect? origin}) async {
    try {
      final file = await buildPdf(c);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf', name: 'Promofy-cupon-${c.code}.pdf')],
        subject: 'Cupón Promofy · ${c.businessName}',
        text: '${c.discountLabel} en ${c.businessName} · código ${c.code}',
        sharePositionOrigin: origin,
      );
      return null;
    } catch (_) {
      return 'No pudimos crear el PDF.';
    }
  }

  /// Shares the coupon picture (e.g. to send it to yourself on WhatsApp).
  static Future<String?> shareImage(SavedCoupon c, {Rect? origin}) async {
    try {
      final png = await renderPng(c);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Promofy-cupon-${c.code}.png');
      await file.writeAsBytes(png, flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png', name: 'Promofy-cupon-${c.code}.png')],
        subject: 'Cupón Promofy · ${c.businessName}',
        sharePositionOrigin: origin,
      );
      return null;
    } catch (_) {
      return 'No pudimos compartir la imagen.';
    }
  }

  // ── helpers ────────────────────────────────────────────────────────────────

  static String _spaced(String code) =>
      code.length == 8 ? '${code.substring(0, 4)} ${code.substring(4)}' : code;

  static ui.Paragraph _para(
    String text, {
    required double size,
    FontWeight weight = FontWeight.w400,
    required Color color,
    required double width,
    TextAlign align = TextAlign.left,
    int? maxLines,
    double letterSpacing = 0,
    double? height,
  }) {
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign: align,
      maxLines: maxLines,
      ellipsis: maxLines != null ? '…' : null,
      fontFamily: 'Poppins',
    ))
      ..pushStyle(ui.TextStyle(
        color: color,
        fontSize: size,
        fontWeight: weight,
        fontFamily: 'Poppins',
        letterSpacing: letterSpacing,
        height: height,
      ))
      ..addText(text);
    return b.build()..layout(ui.ParagraphConstraints(width: width));
  }

  static void _drawImage(Canvas canvas, ui.Image img, Rect dst, {BoxFit fit = BoxFit.cover}) {
    final src = Size(img.width.toDouble(), img.height.toDouble());
    final fitted = applyBoxFit(fit, src, dst.size);
    final s = Alignment.center.inscribe(fitted.source, Offset.zero & src);
    final d = Alignment.center.inscribe(fitted.destination, dst);
    canvas.drawImageRect(img, s, d, Paint()..filterQuality = FilterQuality.high);
  }

  static Future<ui.Image?> _assetImage(String path) async {
    try {
      final data = await rootBundle.load(path);
      return _decode(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  /// From the image cache when possible, so it also works offline.
  static Future<ui.Image?> _networkImage(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final file = await DefaultCacheManager().getSingleFile(url).timeout(const Duration(seconds: 6));
      return _decode(await file.readAsBytes());
    } catch (_) {
      return null;
    }
  }

  static Future<ui.Image?> _decode(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return null;
    }
  }
}
