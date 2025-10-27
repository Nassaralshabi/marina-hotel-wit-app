import 'package:drift/drift.dart' as d;
import '../local_db.dart';
import '../daos/outbox_dao.dart';
import '../daos/alerts_dao.dart';

/// Repository للتنبيهات العامة - طبقة الأعمال بين UI وDAO
class AlertsRepository {
  AlertsRepository(this.db)
      : outbox = OutboxDao(db),
        dao = AlertsDao(db, OutboxDao(db));
  
  final AppDatabase db;
  final OutboxDao outbox;
  final AlertsDao dao;

  // ======================== دوال المراقبة (Watch) ========================
  
  /// مراقبة جميع التنبيهات
  Stream<List<Alert>> watchAll({
    String? priority,
    String? alertType,
    String? targetShift,
    bool? isRead,
    bool? isActive,
  }) => dao.watchAll(
    priority: priority,
    alertType: alertType,
    targetShift: targetShift,
    isRead: isRead,
    isActive: isActive,
  );

  /// مراقبة التنبيهات غير المقروءة
  Stream<List<Alert>> watchUnread() => dao.watchUnread();

  /// مراقبة تنبيه واحد
  Stream<Alert?> watchOne(int id) => dao.watchById(id);

  // ======================== دوال الاستعلام ========================

  /// قائمة جميع التنبيهات مع فلترة متقدمة
  Future<List<Alert>> getAll({
    String? search,
    String? priority,
    String? alertType,
    String? targetShift,
    bool? isRead,
    bool? isActive,
    int? limit,
    int? offset,
  }) => dao.listAll(
    search: search,
    priority: priority,
    alertType: alertType,
    targetShift: targetShift,
    isRead: isRead,
    isActive: isActive,
    limit: limit,
    offset: offset,
  );

  /// قائمة التنبيهات حسب النوبة
  Future<List<Alert>> getByShift(String shift) => dao.listByShift(shift);

  /// قائمة التنبيهات حسب الأولوية
  Future<List<Alert>> getByPriority(String priority) => dao.listByPriority(priority);

  /// قائمة التنبيهات غير المقروءة
  Future<List<Alert>> getUnread() => dao.listUnread();

  /// قائمة التنبيهات النشطة
  Future<List<Alert>> getActive() => dao.listActive();

  /// قائمة التنبيهات المنتهية الصلاحية
  Future<List<Alert>> getExpired() => dao.listExpired();

  /// البحث عن تنبيه بالمعرف
  Future<Alert?> getById(int id) => dao.getById(id);

  // ======================== دوال الإنشاء والتعديل ========================

  /// إنشاء تنبيه جديد
  Future<int> create({
    required String title,
    required String content,
    String priority = 'medium', // high, medium, low
    String alertType = 'general', // general, maintenance, system, etc.
    String targetShift = 'all', // morning, evening, night, all
    bool isRead = false,
    bool isActive = true,
    DateTime? expiresAt,
    required String createdBy,
  }) {
    return dao.insertOne(
      AlertsCompanion(
        title: d.Value(title),
        content: d.Value(content),
        priority: d.Value(priority),
        alertType: d.Value(alertType),
        targetShift: d.Value(targetShift),
        isRead: d.Value(isRead ? 1 : 0),
        isActive: d.Value(isActive ? 1 : 0),
        expiresAt: d.Value(expiresAt?.millisecondsSinceEpoch),
        createdBy: d.Value(createdBy),
      ),
    );
  }

  /// تحديث تنبيه موجود
  Future<bool> update(
    int id, {
    String? title,
    String? content,
    String? priority,
    String? alertType,
    String? targetShift,
    bool? isRead,
    bool? isActive,
    DateTime? expiresAt,
    bool clearExpiry = false,
  }) {
    return dao.updateOne(
      id,
      AlertsCompanion(
        title: title != null ? d.Value(title) : const d.Value.absent(),
        content: content != null ? d.Value(content) : const d.Value.absent(),
        priority: priority != null ? d.Value(priority) : const d.Value.absent(),
        alertType: alertType != null ? d.Value(alertType) : const d.Value.absent(),
        targetShift: targetShift != null ? d.Value(targetShift) : const d.Value.absent(),
        isRead: isRead != null ? d.Value(isRead ? 1 : 0) : const d.Value.absent(),
        isActive: isActive != null ? d.Value(isActive ? 1 : 0) : const d.Value.absent(),
        expiresAt: clearExpiry 
          ? const d.Value(null) 
          : expiresAt != null 
            ? d.Value(expiresAt.millisecondsSinceEpoch) 
            : const d.Value.absent(),
      ),
    );
  }

  // ======================== دوال العمليات السريعة ========================

  /// وضع علامة مقروء
  Future<bool> markAsRead(int id) => dao.markAsRead(id);

  /// وضع علامة غير مقروء
  Future<bool> markAsUnread(int id) => dao.markAsUnread(id);

  /// تفعيل تنبيه
  Future<bool> activate(int id) => dao.activate(id);

  /// إلغاء تفعيل تنبيه
  Future<bool> deactivate(int id) => dao.deactivate(id);

  /// حذف تنبيه (حذف ناعم)
  Future<bool> delete(int id) => dao.softDelete(id);

  /// حذف تنبيه نهائياً (من قاعدة البيانات)
  Future<bool> deleteCompletely(int id) => dao.hardDelete(id);

  // ======================== دوال الإحصائيات ========================

  /// الحصول على إحصائيات شاملة للتنبيهات
  Future<AlertsStatistics> getStatistics() async {
    final stats = await dao.getStatistics();
    return AlertsStatistics(
      total: stats['total'] ?? 0,
      unread: stats['unread'] ?? 0,
      highPriority: stats['highPriority'] ?? 0,
      active: stats['active'] ?? 0,
      expired: stats['expired'] ?? 0,
    );
  }

  /// عدد التنبيهات غير المقروءة لنوبة معينة
  Future<int> getUnreadCountForShift(String shift) async {
    final unreadList = await dao.listAll(
      targetShift: shift,
      isRead: false,
      isActive: true,
    );
    return unreadList.length;
  }

  /// عدد التنبيهات عالية الأولوية غير المقروءة
  Future<int> getHighPriorityUnreadCount() async {
    final highPriorityUnread = await dao.listAll(
      priority: 'high',
      isRead: false,
      isActive: true,
    );
    return highPriorityUnread.length;
  }

  // ======================== دوال الصيانة ========================

  /// تنظيف التنبيهات المنتهية الصلاحية القديمة
  Future<int> cleanupExpiredAlerts({int daysOld = 30}) => 
    dao.cleanupExpired(daysOld: daysOld);

  /// تحديث التنبيهات المنتهية الصلاحية (إلغاء تفعيلها)
  Future<int> deactivateExpiredAlerts() async {
    final expired = await dao.listExpired();
    int count = 0;
    for (final alert in expired) {
      if (alert.isActive == 1) {
        final success = await dao.deactivate(alert.id);
        if (success) count++;
      }
    }
    return count;
  }

  // ======================== دوال البحث المتقدم ========================

  /// البحث في التنبيهات بكلمات مفتاحية
  Future<List<Alert>> search(String query, {
    String? priority,
    String? targetShift,
    bool onlyActive = true,
  }) => dao.listAll(
    search: query,
    priority: priority,
    targetShift: targetShift,
    isActive: onlyActive ? true : null,
  );

  /// الحصول على التنبيهات التي ستنتهي صلاحيتها خلال فترة معينة
  Future<List<Alert>> getExpiringWithinDays(int days) async {
    final allActive = await dao.listActive();
    final cutoffDate = DateTime.now().add(Duration(days: days));
    
    return allActive.where((alert) {
      if (alert.expiresAt == null) return false;
      final expiryDate = DateTime.fromMillisecondsSinceEpoch(alert.expiresAt!);
      return expiryDate.isBefore(cutoffDate) && expiryDate.isAfter(DateTime.now());
    }).toList();
  }

  // ======================== دوال المعالجة المتقدمة ========================

  /// نسخ تنبيه موجود مع تعديلات
  Future<int> duplicateAlert(int id, {
    String? newTitle,
    String? targetShift,
    DateTime? newExpiresAt,
  }) async {
    final original = await dao.getById(id);
    if (original == null) throw Exception('التنبيه غير موجود');

    return dao.insertOne(
      AlertsCompanion(
        title: d.Value(newTitle ?? '${original.title} (نسخة)'),
        content: d.Value(original.content),
        priority: d.Value(original.priority),
        alertType: d.Value(original.alertType),
        targetShift: d.Value(targetShift ?? original.targetShift),
        isRead: const d.Value(0), // جعل النسخة غير مقروءة
        isActive: d.Value(original.isActive),
        expiresAt: d.Value(newExpiresAt?.millisecondsSinceEpoch ?? original.expiresAt),
        createdBy: d.Value(original.createdBy),
      ),
    );
  }

  /// تحديث عدة تنبيهات مرة واحدة
  Future<List<bool>> batchUpdate(List<int> ids, {
    bool? isRead,
    bool? isActive,
    String? priority,
  }) async {
    final results = <bool>[];
    for (final id in ids) {
      final success = await dao.updateOne(
        id,
        AlertsCompanion(
          isRead: isRead != null ? d.Value(isRead ? 1 : 0) : const d.Value.absent(),
          isActive: isActive != null ? d.Value(isActive ? 1 : 0) : const d.Value.absent(),
          priority: priority != null ? d.Value(priority) : const d.Value.absent(),
        ),
      );
      results.add(success);
    }
    return results;
  }

  /// وضع علامة مقروء على جميع التنبيهات
  Future<int> markAllAsRead({String? targetShift}) async {
    final unreadAlerts = await dao.listAll(
      isRead: false,
      isActive: true,
      targetShift: targetShift,
    );
    
    int successCount = 0;
    for (final alert in unreadAlerts) {
      final success = await dao.markAsRead(alert.id);
      if (success) successCount++;
    }
    
    return successCount;
  }
}

/// فئة لإحصائيات التنبيهات
class AlertsStatistics {
  final int total;
  final int unread;
  final int highPriority;
  final int active;
  final int expired;

  const AlertsStatistics({
    required this.total,
    required this.unread,
    required this.highPriority,
    required this.active,
    required this.expired,
  });

  /// إحصائية مخصصة بناء على معايير محددة
  static Future<AlertsStatistics> custom(AlertsDao dao, {
    String? priority,
    String? alertType,
    String? targetShift,
  }) async {
    final allAlerts = await dao.listAll(
      priority: priority,
      alertType: alertType,
      targetShift: targetShift,
    );

    final unreadAlerts = allAlerts.where((a) => a.isRead == 0).toList();
    final highPriorityAlerts = allAlerts.where((a) => a.priority == 'high').toList();
    final activeAlerts = allAlerts.where((a) => a.isActive == 1).toList();
    
    final now = DateTime.now().millisecondsSinceEpoch;
    final expiredAlerts = allAlerts.where((a) => 
      a.expiresAt != null && a.expiresAt! < now
    ).toList();

    return AlertsStatistics(
      total: allAlerts.length,
      unread: unreadAlerts.length,
      highPriority: highPriorityAlerts.length,
      active: activeAlerts.length,
      expired: expiredAlerts.length,
    );
  }

  @override
  String toString() {
    return 'AlertsStatistics(total: $total, unread: $unread, highPriority: $highPriority, active: $active, expired: $expired)';
  }
}