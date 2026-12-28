import 'deal_alerts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'package:promofy/config/i18n.dart';

/// Deal notifications with a custom chime and a rich preview card
/// (deal photo + business logo + business name + discount).
class NotificationService {
  NotificationService._();
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;

  /// Set by the app so a tapped notification can open its deal.
  static GoRouter? router;

  static const _channelId = 'promofy_deals_v2';
  static String get _channelName => tr('Ofertas cerca de ti');
  static String get _channelDesc => tr('Alertas cuando tienes una oferta cerca');
  static const _ordersChannelId = 'promofy_orders_v1';
  static String get _ordersChannelName => tr('Pedidos y citas');
  static String get _ordersChannelDesc => tr('Pedidos nuevos, citas y cambios de estado');
  static const _sound = RawResourceAndroidNotificationSound('promofy_chime');
  static final _vibration = Int64List.fromList([0, 90, 70, 140]);

  /// Button under the deal picture: opens the deal and claims the coupon.
  static const claimAction = 'claim';
  static String get claimLabel => tr('Quiero mi cupón');
  static const _iosCategory = 'PROMOFY_DEAL';

  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  final AuthService _authService = AuthService();
  bool _ready = false;

  Future<void> initialize() async {
    try {
      await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true);
    } catch (_) {}

    await _ensureLocal();

    try {
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {}

    // App opened by tapping a notification while it was closed.
    try {
      final launch = await _local.getNotificationAppLaunchDetails();
      final r = launch?.notificationResponse;
      final id = r?.payload;
      if ((launch?.didNotificationLaunchApp ?? false) && id != null && id.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 1200),
            () => _openPromotion(id, claim: r?.actionId == claimAction));
      }
    } catch (_) {}

    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await _authService.updatePushToken(token, Platform.isIOS ? 'ios' : 'android');
      }
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        _authService.updatePushToken(token, Platform.isIOS ? 'ios' : 'android').catchError((_) {});
      });
    } catch (_) {}

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen((m) {
      final route = m.data['route']?.toString();
      if (route != null) return _openRoute(route);
      final id = m.data['promotion_id']?.toString();
      if (id != null) _openPromotion(id);
    });
    // Opened from a push while the app was closed (iOS shows those itself).
    try {
      final first = await FirebaseMessaging.instance.getInitialMessage();
      final route = first?.data['route']?.toString();
      if (route != null) Future.delayed(const Duration(milliseconds: 600), () => _openRoute(route));
    } catch (_) {}
  }

  Future<void> _ensureLocal() async {
    if (_ready) return;
    try {
      final init = InitializationSettings(
        android: const AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
          notificationCategories: [
            DarwinNotificationCategory(_iosCategory, actions: [
              DarwinNotificationAction.plain(claimAction, claimLabel,
                  options: {DarwinNotificationActionOption.foreground}),
            ]),
          ],
        ),
      );
      await _local.initialize(init, onDidReceiveNotificationResponse: (r) {
        final id = r.payload;
        if (id == null || id.isEmpty) return;
        if (id.startsWith(_routePrefix)) {
          _openRoute(id.substring(_routePrefix.length));
        } else {
          _openPromotion(id, claim: r.actionId == claimAction);
        }
      });
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.max,
            playSound: true,
            sound: _sound,
            enableVibration: true,
            vibrationPattern: _vibration,
            enableLights: true,
            ledColor: const Color(0xFF111215),
          ));
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(AndroidNotificationChannel(
            _ordersChannelId,
            _ordersChannelName,
            description: _ordersChannelDesc,
            importance: Importance.max,
            playSound: true,
            sound: _sound,
            enableVibration: true,
            vibrationPattern: _vibration,
          ));
      _ready = true;
    } catch (e) {
      debugPrint('Local notifications init error: $e');
    }
  }

  static const _routePrefix = 'route:';

  /// Only screens of the app itself: a push can't send the app anywhere else.
  void _openRoute(String route) {
    if (!route.startsWith('/consumer/') && !route.startsWith('/business/')) return;
    try {
      router?.go(route);
    } catch (_) {}
  }

  void _openPromotion(String id, {bool claim = false}) {
    try {
      router?.push('/consumer/promotion/$id${claim ? '?claim=1' : ''}');
    } catch (_) {}
  }

  /// Shows a deal push (data-only message from the notify-deal function).
  /// Also used by the background handler while the app is closed.
  Future<void> showFromPush(Map<String, dynamic> d) async {
    final route = d['route']?.toString();
    if (route != null) return showOrderNotification(d);
    final id = d['promotion_id']?.toString();
    if (id != null) {
      // Each deal is announced once, whether by push or by the app.
      try {
        if (await DealSeen.seen(id)) return;
        await DealSeen.mark(id);
      } catch (_) {}
    }
    await showPromotionNotification(
      title: d['title']?.toString() ?? tr('Hay una oferta cerca'),
      body: d['body']?.toString() ?? tr('Tócale para verla.'),
      promotionId: id,
      imageUrl: d['image_url']?.toString(),
      logoUrl: d['business_logo']?.toString(),
      businessName: d['business_name']?.toString(),
      discountLabel: d['discount_label']?.toString(),
    );
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final n = message.notification;
    final d = message.data;
    if (n == null) {
      showFromPush(d);
      return;
    }
    showPromotionNotification(
      title: n?.title ?? d['title']?.toString() ?? tr('Hay una oferta cerca'),
      body: n?.body ?? d['body']?.toString() ?? tr('Tócale para verla.'),
      promotionId: d['promotion_id']?.toString(),
      imageUrl: d['image_url']?.toString() ?? n?.android?.imageUrl,
      logoUrl: d['business_logo']?.toString(),
      businessName: d['business_name']?.toString(),
      discountLabel: d['discount_label']?.toString(),
    );
  }

  /// An order or appointment push (notify-order): a new one for the business,
  /// or a change for the customer. Tapping it opens [route].
  Future<void> showOrderNotification(Map<String, dynamic> d) async {
    await _ensureLocal();
    final title = d['title']?.toString() ?? tr('Pedidos y citas');
    final body = d['body']?.toString() ?? '';
    final tag = d['tag']?.toString();
    Uint8List? logo;
    final raw = await _download(d['business_logo']?.toString());
    if (raw != null) {
      try {
        logo = await _roundedLogo(raw);
      } catch (_) {}
    }
    await _local.show(
      // One notification per order: a newer status replaces the older one.
      (tag ?? title).hashCode & 0x7fffffff,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _ordersChannelId,
          _ordersChannelName,
          channelDescription: _ordersChannelDesc,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@drawable/ic_notification',
          color: const Color(0xFF111215),
          largeIcon: logo != null ? ByteArrayAndroidBitmap(logo) : null,
          styleInformation: BigTextStyleInformation(body, contentTitle: title),
          playSound: true,
          sound: _sound,
          enableVibration: true,
          vibrationPattern: _vibration,
          ticker: title,
          category: AndroidNotificationCategory.status,
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true),
      ),
      payload: '$_routePrefix${d['route']}',
    );
  }

  /// Shows a deal alert. When photos are available the expanded view is a
  /// branded card: the deal photo with the business logo, name and discount.
  Future<void> showPromotionNotification({
    required String title,
    required String body,
    String? promotionId,
    String? imageUrl,
    String? logoUrl,
    String? businessName,
    String? discountLabel,
  }) async {
    await _ensureLocal();

    final results = await Future.wait([_download(imageUrl), _download(logoUrl)]);
    final photo = results[0];
    final logo = results[1];

    Uint8List? card;
    if (photo != null) {
      try {
        card = await _composeCard(photo: photo, logo: logo, name: businessName, discount: discountLabel);
      } catch (e) {
        debugPrint('Notification card error: $e');
      }
    }
    Uint8List? roundLogo;
    if (logo != null) {
      try {
        roundLogo = await _roundedLogo(logo);
      } catch (_) {}
    }

    final StyleInformation style = card != null
        ? BigPictureStyleInformation(
            ByteArrayAndroidBitmap(card),
            largeIcon: roundLogo != null ? ByteArrayAndroidBitmap(roundLogo) : null,
            hideExpandedLargeIcon: false,
            contentTitle: title,
            summaryText: body,
          )
        : BigTextStyleInformation(body, contentTitle: title);

    await _local.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@drawable/ic_notification',
          color: const Color(0xFF111215),
          largeIcon: roundLogo != null ? ByteArrayAndroidBitmap(roundLogo) : null,
          styleInformation: style,
          playSound: true,
          sound: _sound,
          enableVibration: true,
          vibrationPattern: _vibration,
          ticker: title,
          category: AndroidNotificationCategory.promo,
          actions: promotionId == null
              ? null
              : [
                  AndroidNotificationAction(claimAction, claimLabel,
                      showsUserInterface: true, cancelNotification: true),
                ],
        ),
        iOS: const DarwinNotificationDetails(
            presentAlert: true, presentBadge: true, presentSound: true, categoryIdentifier: _iosCategory),
      ),
      payload: promotionId,
    );
  }

  Future<Uint8List?> _download(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) return res.bodyBytes;
    } catch (_) {}
    return null;
  }

  Future<ui.Image> _decode(Uint8List bytes, {int? width}) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
    return (await codec.getNextFrame()).image;
  }

  /// 1024×512 card: photo (cover) + dark fade + logo + name + discount pill.
  Future<Uint8List> _composeCard({
    required Uint8List photo,
    Uint8List? logo,
    String? name,
    String? discount,
  }) async {
    const w = 1024.0, h = 512.0;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, const Rect.fromLTWH(0, 0, w, h));

    final img = await _decode(photo, width: 1200);
    final scale = [w / img.width, h / img.height].reduce((a, b) => a > b ? a : b);
    final sw = w / scale, sh = h / scale;
    final src = Rect.fromLTWH((img.width - sw) / 2, (img.height - sh) / 2, sw, sh);
    c.drawImageRect(img, src, const Rect.fromLTWH(0, 0, w, h), Paint()..filterQuality = FilterQuality.high);

    c.drawRect(
      const Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, h * 0.35),
          const Offset(0, h),
          [const Color(0x00000000), const Color(0xE60A0A0C)],
        ),
    );

    // Discount pill (top-left).
    if (discount != null && discount.isNotEmpty) {
      final p = _text(discount, 40, FontWeight.w700, const Color(0xFF111215), 600);
      final pill = RRect.fromRectAndRadius(
          Rect.fromLTWH(36, 36, p.maxIntrinsicWidth + 56, 76), const Radius.circular(28));
      c.drawRRect(pill, Paint()..color = Colors.white);
      c.drawParagraph(p, Offset(64, 36 + (76 - p.height) / 2));
    }

    // Logo tile (bottom-left) with a white frame.
    var textLeft = 40.0;
    if (logo != null) {
      const size = 128.0;
      const box = Rect.fromLTWH(40, h - 40 - size, size, size);
      c.drawRRect(RRect.fromRectAndRadius(box.inflate(6), const Radius.circular(40)), Paint()..color = Colors.white);
      final li = await _decode(logo, width: 256);
      c.save();
      c.clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(34)));
      final m = li.width < li.height ? li.width.toDouble() : li.height.toDouble();
      c.drawImageRect(li, Rect.fromLTWH((li.width - m) / 2, (li.height - m) / 2, m, m), box,
          Paint()..filterQuality = FilterQuality.high);
      c.restore();
      textLeft = 40 + size + 30;
    }

    // Business name + caption.
    if (name != null && name.isNotEmpty) {
      final maxW = w - textLeft - 40;
      final title = _text(name, 52, FontWeight.w700, Colors.white, maxW);
      c.drawParagraph(title, Offset(textLeft, h - 52 - title.height));
    }

    final out = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<Uint8List> _roundedLogo(Uint8List bytes) async {
    const s = 192.0;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, const Rect.fromLTWH(0, 0, s, s));
    final li = await _decode(bytes, width: 256);
    c.clipRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, s, s), const Radius.circular(56)));
    final m = li.width < li.height ? li.width.toDouble() : li.height.toDouble();
    c.drawImageRect(li, Rect.fromLTWH((li.width - m) / 2, (li.height - m) / 2, m, m),
        const Rect.fromLTWH(0, 0, s, s), Paint()..filterQuality = FilterQuality.high);
    final out = await rec.endRecording().toImage(s.toInt(), s.toInt());
    return (await out.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }

  ui.Paragraph _text(String text, double size, FontWeight weight, Color color, double maxWidth) {
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(
      fontFamily: 'Jakarta',
      fontSize: size,
      fontWeight: weight,
      maxLines: 1,
      ellipsis: '…',
    ))
      ..pushStyle(ui.TextStyle(color: color, letterSpacing: size > 45 ? -1 : 0))
      ..addText(text);
    final p = b.build()..layout(ui.ParagraphConstraints(width: maxWidth));
    return p;
  }
}
