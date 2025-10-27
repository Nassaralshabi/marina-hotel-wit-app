import 'package:drift/drift.dart';
import '../../utils/id.dart';
import '../../utils/time.dart';
import '../local_db.dart';
import 'outbox_dao.dart';

part 'alerts_dao.g.dart';

@DriftAccessor(tables: [Alerts])
class AlertsDao extends DatabaseAccessor<AppDatabase> with _$AlertsDaoMixin {
  AlertsDao(AppDatabase db, this.outboxDao) : super(db);
  final OutboxDao outboxDao;

  /// قائمة جميع التنبيهات مع إمكانية البحث والفلترة
  Future<List<Alert>> listAll({
    String? search,
    String? priority,
    String? alertType,
    String? targetShift,
    bool? isRead,
    bool? isActive,
    bool includeDeleted = false,
    int? limit,
    int? offset
  }) async {
    final q = select(alerts);
    
    // فلترة المحذوفة
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    
    // فلترة حسب الأولوية
    if (priority != null && priority.isNotEmpty) {
      q.where((t) => t.priority.equals(priority));
    }
    
    // فلترة حسب نوع التنبيه
    if (alertType != null && alertType.isNotEmpty) {
      q.where((t) => t.alertType.equals(alertType));
    }
    
    // فلترة حسب النوبة المستهدفة
    if (targetShift != null && targetShift.isNotEmpty) {
      q.where((t) => t.targetShift.equals(targetShift));
    }
    
    // فلترة حسب حالة القراءة
    if (isRead != null) {
      q.where((t) => t.isRead.equals(isRead ? 1 : 0));
    }
    
    // فلترة حسب حالة النشاط
    if (isActive != null) {
      q.where((t) => t.isActive.equals(isActive ? 1 : 0));
    }
    
    // البحث النصي
    if (search != null && search.trim().isNotEmpty) {
      final s = '%${search.trim()}%';
      q.where((t) => t.title.like(s) | t.content.like(s));
    }
    
    // ترتيب حسب التاريخ (الأحدث أولاً)
    q.orderBy([
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    
    // تحديد العدد والإزاحة
    if (limit != null) q.limit(limit, offset: offset ?? 0);
    
    return q.get();
  }

  /// مراقبة جميع التنبيهات
  Stream<List<Alert>> watchAll({
    String? priority,
    String? alertType,
    String? targetShift,
    bool? isRead,
    bool? isActive,
    bool includeDeleted = false
  }) {
    final q = select(alerts);
    
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    if (priority != null) q.where((t) => t.priority.equals(priority));
    if (alertType != null) q.where((t) => t.alertType.equals(alertType));
    if (targetShift != null) q.where((t) => t.targetShift.equals(targetShift));
    if (isRead != null) q.where((t) => t.isRead.equals(isRead ? 1 : 0));
    if (isActive != null) q.where((t) => t.isActive.equals(isActive ? 1 : 0));
    
    q.orderBy([
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    
    return q.watch();
  }

  /// قائمة التنبيهات حسب النوبة
  Future<List<Alert>> listByShift(String shift, {bool includeDeleted = false}) async {
    final q = select(alerts);
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    q.where((t) => t.targetShift.equals(shift) | t.targetShift.equals('all'));
    q.where((t) => t.isActive.equals(1));
    q.orderBy([
      (t) => OrderingTerm(expression: t.priority, mode: OrderingMode.asc), // عالية أولاً
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    return q.get();
  }

  /// قائمة التنبيهات حسب الأولوية
  Future<List<Alert>> listByPriority(String priority, {bool includeDeleted = false}) async {
    final q = select(alerts);
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    q.where((t) => t.priority.equals(priority));
    q.where((t) => t.isActive.equals(1));
    q.orderBy([
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    return q.get();
  }

  /// قائمة التنبيهات غير المقروءة
  Future<List<Alert>> listUnread({bool includeDeleted = false}) async {
    final q = select(alerts);
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    q.where((t) => t.isRead.equals(0));
    q.where((t) => t.isActive.equals(1));
    q.orderBy([
      (t) => OrderingTerm(expression: t.priority, mode: OrderingMode.asc), // عالية أولاً
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    return q.get();
  }

  /// مراقبة التنبيهات غير المقروءة
  Stream<List<Alert>> watchUnread({bool includeDeleted = false}) {
    final q = select(alerts);
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    q.where((t) => t.isRead.equals(0));
    q.where((t) => t.isActive.equals(1));
    q.orderBy([
      (t) => OrderingTerm(expression: t.priority, mode: OrderingMode.asc),
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    return q.watch();
  }

  /// قائمة التنبيهات النشطة
  Future<List<Alert>> listActive({bool includeDeleted = false}) async {
    final q = select(alerts);
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    q.where((t) => t.isActive.equals(1));
    q.orderBy([
      (t) => OrderingTerm(expression: t.priority, mode: OrderingMode.asc),
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
    ]);
    return q.get();
  }

  /// قائمة التنبيهات المنتهية الصلاحية
  Future<List<Alert>> listExpired({bool includeDeleted = false}) async {
    final now = Time.nowEpoch();
    final q = select(alerts);
    if (!includeDeleted) q.where((t) => t.deletedAt.isNull());
    q.where((t) => t.expiresAt.isNotNull() & t.expiresAt.isSmallerThanValue(now));
    q.orderBy([
      (t) => OrderingTerm(expression: t.expiresAt, mode: OrderingMode.desc)
    ]);
    return q.get();
  }

  /// البحث عن تنبيه بالمعرف
  Future<Alert?> getById(int id) => 
    (select(alerts)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// مراقبة تنبيه بالمعرف
  Stream<Alert?> watchById(int id) => 
    (select(alerts)..where((t) => t.id.equals(id))).watchSingleOrNull();

  /// إدراج تنبيه جديد
  Future<int> insertOne(AlertsCompanion data, {bool originIsServer = false}) async {
    final now = Time.nowEpoch();
    final uu = data.localUuid.present ? data.localUuid.value : IdGen.uuid();
    final comp = data.copyWith(
      localUuid: Value(uu),
      createdAt: Value(now),
      updatedAt: Value(now),
      lastModified: Value(now),
      origin: Value(originIsServer ? 'server' : 'local'),
    );
    
    final id = await into(alerts).insert(comp);
    
    // إضافة إلى Outbox للمزامنة
    if (!originIsServer) {
      await outboxDao.enqueue('alerts', 'create', uu, comp.toColumns(false));
    }
    
    return id;
  }

  /// تحديث تنبيه موجود
  Future<bool> updateOne(int id, AlertsCompanion data, {bool originIsServer = false}) async {
    final existing = await getById(id);
    if (existing == null) return false;

    final now = Time.nowEpoch();
    final comp = data.copyWith(
      updatedAt: Value(now),
      lastModified: Value(now),
    );
    
    final success = await (update(alerts)..where((t) => t.id.equals(id))).write(comp);
    
    // إضافة إلى Outbox للمزامنة
    if (success > 0 && !originIsServer) {
      await outboxDao.enqueue('alerts', 'update', existing.localUuid, comp.toColumns(false));
    }
    
    return success > 0;
  }

  /// وضع علامة مقروء على تنبيه
  Future<bool> markAsRead(int id, {bool originIsServer = false}) async {
    return updateOne(id, const AlertsCompanion(isRead: Value(1)), originIsServer: originIsServer);
  }

  /// وضع علامة غير مقروء على تنبيه
  Future<bool> markAsUnread(int id, {bool originIsServer = false}) async {
    return updateOne(id, const AlertsCompanion(isRead: Value(0)), originIsServer: originIsServer);
  }

  /// تفعيل تنبيه
  Future<bool> activate(int id, {bool originIsServer = false}) async {
    return updateOne(id, const AlertsCompanion(isActive: Value(1)), originIsServer: originIsServer);
  }

  /// إلغاء تفعيل تنبيه
  Future<bool> deactivate(int id, {bool originIsServer = false}) async {
    return updateOne(id, const AlertsCompanion(isActive: Value(0)), originIsServer: originIsServer);
  }

  /// حذف ناعم لتنبيه
  Future<bool> softDelete(int id, {bool originIsServer = false}) async {
    final existing = await getById(id);
    if (existing == null) return false;

    final now = Time.nowEpoch();
    final comp = AlertsCompanion(
      deletedAt: Value(now),
      updatedAt: Value(now),
      lastModified: Value(now),
    );
    
    final success = await (update(alerts)..where((t) => t.id.equals(id))).write(comp);
    
    // إضافة إلى Outbox للمزامنة
    if (success > 0 && !originIsServer) {
      await outboxDao.enqueue('alerts', 'delete', existing.localUuid, comp.toColumns(false));
    }
    
    return success > 0;
  }

  /// حذف صعب لتنبيه (من قاعدة البيانات نهائياً)
  Future<bool> hardDelete(int id) async {
    final success = await (delete(alerts)..where((t) => t.id.equals(id))).go();
    return success > 0;
  }

  /// إحصائيات التنبيهات
  Future<Map<String, int>> getStatistics() async {
    final totalQuery = selectOnly(alerts)
      ..addColumns([alerts.id.count()])
      ..where(alerts.deletedAt.isNull());
    final total = await totalQuery.getSingle();

    final unreadQuery = selectOnly(alerts)
      ..addColumns([alerts.id.count()])
      ..where(alerts.deletedAt.isNull() & alerts.isRead.equals(0) & alerts.isActive.equals(1));
    final unread = await unreadQuery.getSingle();

    final highPriorityQuery = selectOnly(alerts)
      ..addColumns([alerts.id.count()])
      ..where(alerts.deletedAt.isNull() & alerts.priority.equals('high') & alerts.isActive.equals(1));
    final highPriority = await highPriorityQuery.getSingle();

    final activeQuery = selectOnly(alerts)
      ..addColumns([alerts.id.count()])
      ..where(alerts.deletedAt.isNull() & alerts.isActive.equals(1));
    final active = await activeQuery.getSingle();

    final now = Time.nowEpoch();
    final expiredQuery = selectOnly(alerts)
      ..addColumns([alerts.id.count()])
      ..where(alerts.deletedAt.isNull() & alerts.expiresAt.isNotNull() & alerts.expiresAt.isSmallerThanValue(now));
    final expired = await expiredQuery.getSingle();

    return {
      'total': total.read(alerts.id.count()) ?? 0,
      'unread': unread.read(alerts.id.count()) ?? 0,
      'highPriority': highPriority.read(alerts.id.count()) ?? 0,
      'active': active.read(alerts.id.count()) ?? 0,
      'expired': expired.read(alerts.id.count()) ?? 0,
    };
  }

  /// تنظيف التنبيهات المنتهية الصلاحية القديمة
  Future<int> cleanupExpired({int daysOld = 30}) async {
    final cutoffDate = Time.nowEpoch() - (daysOld * 24 * 60 * 60 * 1000);
    return await (delete(alerts)
      ..where((t) => 
        t.expiresAt.isNotNull() & 
        t.expiresAt.isSmallerThanValue(cutoffDate) & 
        t.deletedAt.isNotNull()
      )).go();
  }
}