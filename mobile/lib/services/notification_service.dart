import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/alert_models.dart';
import '../utils/time.dart';

/// خدمة الإشعارات المحلية الشاملة
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  /// مثيل مكتبة الإشعارات المحلية
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  
  /// حالة تهيئة الخدمة
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;
  
  /// إعدادات الإشعارات الافتراضية
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  bool _highPriorityEnabled = true;
  String _soundFile = 'default';
  
  /// معرفات قنوات الإشعارات
  static const String _channelIdGeneral = 'marina_alerts_general';
  static const String _channelIdHighPriority = 'marina_alerts_high_priority';
  static const String _channelIdMaintenance = 'marina_alerts_maintenance';
  static const String _channelIdEmergency = 'marina_alerts_emergency';
  
  /// أسماء القنوات
  static const String _channelNameGeneral = 'التنبيهات العامة';
  static const String _channelNameHighPriority = 'التنبيهات عالية الأولوية';
  static const String _channelNameMaintenance = 'تنبيهات الصيانة';
  static const String _channelNameEmergency = 'تنبيهات الطوارئ';
  
  /// أوصاف القنوات
  static const String _channelDescGeneral = 'التنبيهات العامة للفندق';
  static const String _channelDescHighPriority = 'التنبيهات المهمة التي تتطلب انتباه فوري';
  static const String _channelDescMaintenance = 'تنبيهات الصيانة والأعطال';
  static const String _channelDescEmergency = 'تنبيهات الطوارئ والحالات الحرجة';

  /// تهيئة خدمة الإشعارات
  Future<bool> initialize() async {
    try {
      // إعدادات Android
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      
      // إعدادات iOS (في حال دعم iOS مستقبلاً)
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      
      // إعدادات التهيئة العامة
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      
      // تهيئة المكتبة
      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      
      // إنشاء قنوات الإشعارات
      await _createNotificationChannels();
      
      _isInitialized = true;
      debugPrint('✅ تم تهيئة خدمة الإشعارات بنجاح');
      return true;
      
    } catch (e) {
      debugPrint('❌ فشل في تهيئة خدمة الإشعارات: $e');
      return false;
    }
  }

  /// إنشاء قنوات الإشعارات
  Future<void> _createNotificationChannels() async {
    if (!Platform.isAndroid) return;

    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    // قناة التنبيهات العامة
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdGeneral,
        _channelNameGeneral,
        description: _channelDescGeneral,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        enableVibration: true,
        enableLights: true,
        ledColor: Colors.blue,
      ),
    );

    // قناة التنبيهات عالية الأولوية
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdHighPriority,
        _channelNameHighPriority,
        description: _channelDescHighPriority,
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        enableLights: true,
        ledColor: Colors.red,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('notification_high'),
      ),
    );

    // قناة تنبيهات الصيانة
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdMaintenance,
        _channelNameMaintenance,
        description: _channelDescMaintenance,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        enableVibration: true,
        enableLights: true,
        ledColor: Colors.orange,
      ),
    );

    // قناة تنبيهات الطوارئ
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdEmergency,
        _channelNameEmergency,
        description: _channelDescEmergency,
        importance: Importance.max,
        priority: Priority.max,
        enableVibration: true,
        enableLights: true,
        ledColor: Colors.red,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('emergency_sound'),
      ),
    );
  }

  /// معالج النقر على الإشعار
  void _onNotificationTapped(NotificationResponse response) {
    final payload = response.payload;
    debugPrint('تم النقر على إشعار: $payload');
    
    if (payload != null) {
      // يمكن إضافة منطق التنقل هنا
      // مثال: الانتقال إلى صفحة التنبيه المحدد
      try {
        final alertId = int.parse(payload);
        debugPrint('سيتم فتح التنبيه رقم: $alertId');
        // TODO: إضافة منطق التنقل
      } catch (e) {
        debugPrint('خطأ في تحليل معرف التنبيه من payload: $e');
      }
    }
  }

  /// طلب أذونات الإشعارات
  Future<bool> requestPermissions() async {
    try {
      // فحص الأذونات الحالية
      final notificationStatus = await Permission.notification.status;
      
      if (notificationStatus.isGranted) {
        debugPrint('✅ أذونات الإشعارات ممنوحة مسبقاً');
        return true;
      }
      
      if (notificationStatus.isDenied) {
        // طلب الأذونات
        final result = await Permission.notification.request();
        if (result.isGranted) {
          debugPrint('✅ تم منح أذونات الإشعارات');
          return true;
        } else {
          debugPrint('❌ تم رفض أذونات الإشعارات');
          return false;
        }
      }
      
      if (notificationStatus.isPermanentlyDenied) {
        debugPrint('⚠️ أذونات الإشعارات مرفوضة نهائياً - يجب فتح الإعدادات');
        return false;
      }
      
      return false;
    } catch (e) {
      debugPrint('❌ خطأ في طلب أذونات الإشعارات: $e');
      return false;
    }
  }

  /// فحص حالة أذونات الإشعارات
  Future<PermissionStatus> getNotificationPermissionStatus() async {
    return await Permission.notification.status;
  }

  /// فتح إعدادات التطبيق
  Future<void> openAppSettings() async {
    await openAppSettings();
  }

  /// عرض إشعار للتنبيه
  Future<bool> showAlertNotification(AlertModel alert) async {
    if (!_isInitialized) {
      debugPrint('⚠️ خدمة الإشعارات غير مُهيأة');
      return false;
    }

    try {
      final channelId = _getChannelIdForAlert(alert);
      final notificationId = alert.id;
      
      final androidDetails = AndroidNotificationDetails(
        channelId,
        _getChannelNameForId(channelId),
        channelDescription: _getChannelDescForId(channelId),
        importance: _getImportanceForAlert(alert),
        priority: _getPriorityForAlert(alert),
        ticker: alert.title,
        enableVibration: _vibrationEnabled && alert.priority.isHigh,
        enableLights: true,
        ledColor: alert.priority.color,
        color: alert.alertType.color,
        playSound: _soundEnabled,
        sound: _getSoundForAlert(alert),
        styleInformation: BigTextStyleInformation(
          alert.content,
          htmlFormatBigText: true,
          contentTitle: alert.title,
          htmlFormatContentTitle: true,
          summaryText: _getSummaryText(alert),
          htmlFormatSummaryText: true,
        ),
        when: alert.createdAt.millisecondsSinceEpoch,
        category: AndroidNotificationCategory.message,
        visibility: NotificationVisibility.public,
        autoCancel: true,
        ongoing: alert.priority == AlertPriority.high,
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      
      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      await _notifications.show(
        notificationId,
        alert.title,
        alert.content,
        details,
        payload: alert.id.toString(),
      );
      
      debugPrint('✅ تم عرض إشعار للتنبيه: ${alert.title}');
      return true;
      
    } catch (e) {
      debugPrint('❌ فشل في عرض الإشعار: $e');
      return false;
    }
  }

  /// جدولة إشعار للتنبيه في وقت محدد
  Future<bool> scheduleAlertNotification(AlertModel alert, DateTime scheduledDate) async {
    if (!_isInitialized) return false;
    
    try {
      final channelId = _getChannelIdForAlert(alert);
      
      final androidDetails = AndroidNotificationDetails(
        channelId,
        _getChannelNameForId(channelId),
        channelDescription: _getChannelDescForId(channelId),
        importance: _getImportanceForAlert(alert),
        priority: _getPriorityForAlert(alert),
      );
      
      const iosDetails = DarwinNotificationDetails();
      
      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      await _notifications.schedule(
        alert.id,
        alert.title,
        alert.content,
        scheduledDate,
        details,
        payload: alert.id.toString(),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      
      debugPrint('✅ تم جدولة إشعار للتنبيه: ${alert.title} في ${scheduledDate}');
      return true;
      
    } catch (e) {
      debugPrint('❌ فشل في جدولة الإشعار: $e');
      return false;
    }
  }

  /// إلغاء إشعار محدد
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
    debugPrint('تم إلغاء الإشعار رقم: $id');
  }

  /// إلغاء جميع الإشعارات
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
    debugPrint('تم إلغاء جميع الإشعارات');
  }

  /// الحصول على قائمة الإشعارات المجدولة
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }

  /// الحصول على قائمة الإشعارات النشطة
  Future<List<ActiveNotification>> getActiveNotifications() async {
    if (Platform.isAndroid) {
      final androidPlugin = _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await androidPlugin?.getActiveNotifications() ?? [];
    }
    return [];
  }

  // ======================== دوال الإعدادات ========================

  /// تفعيل/إلغاء تفعيل الصوت
  void setSoundEnabled(bool enabled) {
    _soundEnabled = enabled;
    debugPrint('تم ${enabled ? 'تفعيل' : 'إلغاء تفعيل'} صوت الإشعارات');
  }

  /// تفعيل/إلغاء تفعيل الاهتزاز
  void setVibrationEnabled(bool enabled) {
    _vibrationEnabled = enabled;
    debugPrint('تم ${enabled ? 'تفعيل' : 'إلغاء تفعيل'} اهتزاز الإشعارات');
  }

  /// تفعيل/إلغاء تفعيل الإشعارات عالية الأولوية
  void setHighPriorityEnabled(bool enabled) {
    _highPriorityEnabled = enabled;
    debugPrint('تم ${enabled ? 'تفعيل' : 'إلغاء تفعيل'} الإشعارات عالية الأولوية');
  }

  /// تحديد ملف الصوت
  void setSoundFile(String soundFile) {
    _soundFile = soundFile;
    debugPrint('تم تحديد ملف الصوت: $soundFile');
  }

  // ======================== دوال مساعدة خاصة ========================

  /// الحصول على معرف القناة للتنبيه
  String _getChannelIdForAlert(AlertModel alert) {
    switch (alert.alertType) {
      case AlertType.emergency:
        return _channelIdEmergency;
      case AlertType.maintenance:
        return _channelIdMaintenance;
      default:
        return alert.priority == AlertPriority.high 
            ? _channelIdHighPriority 
            : _channelIdGeneral;
    }
  }

  /// الحصول على اسم القناة من المعرف
  String _getChannelNameForId(String channelId) {
    switch (channelId) {
      case _channelIdHighPriority:
        return _channelNameHighPriority;
      case _channelIdMaintenance:
        return _channelNameMaintenance;
      case _channelIdEmergency:
        return _channelNameEmergency;
      default:
        return _channelNameGeneral;
    }
  }

  /// الحصول على وصف القناة من المعرف
  String _getChannelDescForId(String channelId) {
    switch (channelId) {
      case _channelIdHighPriority:
        return _channelDescHighPriority;
      case _channelIdMaintenance:
        return _channelDescMaintenance;
      case _channelIdEmergency:
        return _channelDescEmergency;
      default:
        return _channelDescGeneral;
    }
  }

  /// الحصول على أهمية الإشعار للتنبيه
  Importance _getImportanceForAlert(AlertModel alert) {
    if (!_highPriorityEnabled) return Importance.defaultImportance;
    
    switch (alert.priority) {
      case AlertPriority.high:
        return alert.alertType == AlertType.emergency 
            ? Importance.max 
            : Importance.high;
      case AlertPriority.medium:
        return Importance.defaultImportance;
      case AlertPriority.low:
        return Importance.low;
    }
  }

  /// الحصول على أولوية الإشعار للتنبيه
  Priority _getPriorityForAlert(AlertModel alert) {
    if (!_highPriorityEnabled) return Priority.defaultPriority;
    
    switch (alert.priority) {
      case AlertPriority.high:
        return alert.alertType == AlertType.emergency 
            ? Priority.max 
            : Priority.high;
      case AlertPriority.medium:
        return Priority.defaultPriority;
      case AlertPriority.low:
        return Priority.low;
    }
  }

  /// الحصول على ملف الصوت للتنبيه
  RawResourceAndroidNotificationSound? _getSoundForAlert(AlertModel alert) {
    if (!_soundEnabled) return null;
    
    if (alert.alertType == AlertType.emergency) {
      return const RawResourceAndroidNotificationSound('emergency_sound');
    }
    
    if (alert.priority == AlertPriority.high) {
      return const RawResourceAndroidNotificationSound('notification_high');
    }
    
    return null; // استخدام الصوت الافتراضي
  }

  /// الحصول على نص الملخص للإشعار
  String _getSummaryText(AlertModel alert) {
    final parts = <String>[];
    
    parts.add('${alert.priority.displayName} • ${alert.alertType.displayName}');
    
    if (alert.targetShift != TargetShift.all) {
      parts.add('النوبة: ${alert.targetShift.displayName}');
    }
    
    if (alert.expiresAt != null) {
      final now = DateTime.now();
      final expiry = alert.expiresAt!;
      if (expiry.isAfter(now)) {
        final diff = expiry.difference(now);
        if (diff.inDays > 0) {
          parts.add('ينتهي خلال ${diff.inDays} يوم');
        } else if (diff.inHours > 0) {
          parts.add('ينتهي خلال ${diff.inHours} ساعة');
        } else {
          parts.add('ينتهي قريباً');
        }
      }
    }
    
    return parts.join(' • ');
  }

  // ======================== دوال التنظيف والصيانة ========================

  /// تنظيف الإشعارات القديمة
  Future<void> cleanupOldNotifications() async {
    final activeNotifications = await getActiveNotifications();
    final now = DateTime.now();
    
    for (final notification in activeNotifications) {
      // إلغاء الإشعارات التي مر عليها أكثر من 24 ساعة
      if (notification.when != null) {
        final notificationTime = DateTime.fromMillisecondsSinceEpoch(notification.when!);
        if (now.difference(notificationTime).inHours > 24) {
          await cancelNotification(notification.id!);
          debugPrint('تم إلغاء إشعار قديم: ${notification.id}');
        }
      }
    }
  }

  /// تشخيص حالة الخدمة
  Future<Map<String, dynamic>> getDiagnosticInfo() async {
    final permissionStatus = await getNotificationPermissionStatus();
    final pendingNotifications = await getPendingNotifications();
    final activeNotifications = await getActiveNotifications();
    
    return {
      'isInitialized': _isInitialized,
      'permissionStatus': permissionStatus.toString(),
      'soundEnabled': _soundEnabled,
      'vibrationEnabled': _vibrationEnabled,
      'highPriorityEnabled': _highPriorityEnabled,
      'pendingCount': pendingNotifications.length,
      'activeCount': activeNotifications.length,
      'platform': Platform.operatingSystem,
      'soundFile': _soundFile,
    };
  }

  /// إعادة تعيين الإعدادات إلى القيم الافتراضية
  void resetSettings() {
    _soundEnabled = true;
    _vibrationEnabled = true;
    _highPriorityEnabled = true;
    _soundFile = 'default';
    debugPrint('تم إعادة تعيين إعدادات الإشعارات');
  }

  /// إنشاء إشعار تجريبي
  Future<bool> showTestNotification() async {
    if (!_isInitialized) return false;
    
    final testAlert = AlertModel(
      id: 99999,
      title: 'إشعار تجريبي',
      content: 'هذا إشعار تجريبي للتأكد من عمل النظام بشكل صحيح',
      priority: AlertPriority.medium,
      alertType: AlertType.system,
      targetShift: TargetShift.all,
      isRead: false,
      isActive: true,
      createdAt: DateTime.now(),
      createdBy: 'system_test',
    );
    
    return await showAlertNotification(testAlert);
  }
}