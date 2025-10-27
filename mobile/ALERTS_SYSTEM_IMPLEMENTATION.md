# نظام التنبيهات العامة - دليل التنفيذ الشامل

## 📋 ملخص النظام

تم تطوير نظام شامل للتنبيهات العامة في تطبيق فندق Marina مع التكامل الكامل لقاعدة البيانات والإشعارات المحلية. النظام يتبع معمارية Repository Pattern مع Drift للحصول على أفضل أداء ومرونة.

## 🗄️ قاعدة البيانات

### جدول التنبيهات (Alerts)
```sql
CREATE TABLE alerts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,              -- عنوان التنبيه
  content TEXT NOT NULL,            -- محتوى التنبيه
  priority TEXT NOT NULL,           -- الأولوية (high, medium, low)
  alert_type TEXT NOT NULL,         -- نوع التنبيه (general, maintenance, system, etc.)
  target_shift TEXT NOT NULL,       -- النوبة المستهدفة (morning, evening, night, all)
  is_read INTEGER DEFAULT 0,        -- مقروء أم لا
  is_active INTEGER DEFAULT 1,      -- فعال أم لا
  expires_at INTEGER,               -- تاريخ انتهاء الصلاحية
  created_by TEXT NOT NULL,         -- منشئ التنبيه
  
  -- حقول المزامنة
  local_uuid TEXT UNIQUE NOT NULL,
  server_id INTEGER,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  deleted_at INTEGER,
  last_modified INTEGER NOT NULL,
  version INTEGER DEFAULT 1,
  origin TEXT DEFAULT 'local'
);
```

### الترقية
- تم تحديث `schemaVersion` من 3 إلى 4
- تمت إضافة migration script لإنشاء جدول الـ alerts تلقائياً

## 🏗️ البنية المعمارية

### 1. طبقة البيانات (Data Access Objects)
**الملف:** `lib/services/daos/alerts_dao.dart`

**المميزات:**
- جميع عمليات CRUD الأساسية
- دوال فلترة متقدمة:
  - `listByShift()` - تنبيهات حسب النوبة
  - `listByPriority()` - تنبيهات حسب الأولوية  
  - `listUnread()` - التنبيهات غير المقروءة
  - `listActive()` - التنبيهات النشطة
  - `listExpired()` - التنبيهات منتهية الصلاحية
- إحصائيات شاملة
- تنظيف التنبيهات القديمة
- تكامل كامل مع نظام المزامنة

### 2. طبقة المنطق التجاري (Repository)
**الملف:** `lib/services/repositories/alerts_repository.dart`

**المميزات:**
- واجهة برمجية سهلة الاستخدام
- معالجة شاملة للأخطاء
- دوال الإحصائيات المتقدمة
- عمليات متقدمة مثل النسخ والتحديث المتعدد
- إدارة التنبيهات منتهية الصلاحية

### 3. نماذج البيانات (Models)
**الملف:** `lib/models/alert_models.dart`

**التعدادات (Enums):**
```dart
// مستويات الأولوية
enum AlertPriority { high, medium, low }

// أنواع التنبيهات
enum AlertType { 
  general, maintenance, system, security, 
  guest, emergency, training, management 
}

// النوبات المستهدفة
enum TargetShift { morning, evening, night, all }

// حالات التنبيه
enum AlertStatus { active, inactive, completed, expired }
```

**المميزات:**
- Extension methods شاملة لكل enum
- نموذج `AlertModel` للتعامل مع البيانات
- `AlertBuilder` لإنشاء تنبيهات بسهولة
- قوالب جاهزة للتنبيهات الشائعة

## 📱 الإشعارات المحلية

### خدمة الإشعارات
**الملف:** `lib/services/notification_service.dart`

**المميزات:**
- دعم Android كامل مع قنوات متعددة
- إدارة الأذونات تلقائياً
- أنواع إشعارات مختلفة حسب الأولوية والنوع
- جدولة الإشعارات
- إعدادات قابلة للتخصيص (صوت، اهتزاز، إلخ)

**قنوات الإشعارات:**
1. **التنبيهات العامة** - للتنبيهات العادية
2. **عالية الأولوية** - للتنبيهات المهمة
3. **الصيانة** - لتنبيهات الصيانة
4. **الطوارئ** - للحالات الحرجة

### الأذونات المطلوبة
```xml
<!-- AndroidManifest.xml -->
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.VIBRATE"/>
```

### المكتبات المضافة
```yaml
# pubspec.yaml
flutter_local_notifications: ^17.2.1
permission_handler: ^11.3.1
```

## 🖥️ واجهة المستخدم

### شاشة التنبيهات المحدثة
**الملف:** `lib/screens/notes/notes_screen.dart`

**المميزات:**
- **تكامل كامل مع قاعدة البيانات** - بدلاً من البيانات الوهمية
- **4 تبويبات**: الكل، غير مقروءة، عالية الأولوية، النوبة الحالية
- **بحث متقدم** في العناوين والمحتوى
- **فلترة متعددة** حسب النوبة والأولوية والنوع
- **إحصائيات مباشرة** تتحدث تلقائياً
- **عمليات شاملة**: قراءة، تعديل، حذف، إشعار

**العناصر البصرية:**
- بطاقات تنبيه تفاعلية مع شرائط ملونة
- شارات للأولوية والنوع والنوبة
- مؤشرات بصرية للتنبيهات غير المقروءة
- تدرجات لونية للتنبيهات منتهية الصلاحية

## 🔌 التكامل مع النظام

### المقدمون (Providers)
**الملف:** `lib/services/providers.dart`

```dart
// مقدمو الخدمات الجديدة
final alertsRepoProvider = Provider<AlertsRepository>(...);
final notificationServiceProvider = Provider<NotificationService>(...);

// مقدمو البيانات
final alertsListProvider = StreamProvider.autoDispose(...);
final unreadAlertsProvider = StreamProvider.autoDispose(...);
final alertsStatsProvider = FutureProvider.autoDispose(...);
```

## 🚀 تشغيل النظام

### الخطوات المطلوبة:

1. **تحديث المكتبات:**
```bash
flutter pub get
```

2. **إعادة توليد الملفات:**
```bash
flutter packages pub run build_runner build --delete-conflicting-outputs
```

3. **تشغيل التطبيق:**
```bash
flutter run
```

## 📊 دوال الإحصائيات

```dart
// الحصول على إحصائيات شاملة
final stats = await alertsRepo.getStatistics();

// عدد التنبيهات غير المقروءة لنوبة معينة
final unreadCount = await alertsRepo.getUnreadCountForShift('morning');

// عدد التنبيهات عالية الأولوية
final highPriorityCount = await alertsRepo.getHighPriorityUnreadCount();
```

## 🔧 العمليات المتقدمة

### إنشاء تنبيه بسيط:
```dart
final alertId = await alertsRepo.create(
  title: 'تنبيه جديد',
  content: 'وصف التنبيه',
  priority: 'high',
  alertType: 'maintenance',
  targetShift: 'morning',
  createdBy: 'user_id',
);
```

### عرض إشعار:
```dart
final notificationService = NotificationService();
final alert = AlertModel(...);
await notificationService.showAlertNotification(alert);
```

### فلترة التنبيهات:
```dart
final alerts = await alertsRepo.getAll(
  search: 'صيانة',
  priority: 'high',
  targetShift: 'morning',
  isRead: false,
);
```

## 📋 قائمة التحقق للتطوير

### ✅ تم تنفيذه:
- [x] إضافة جدول التنبيهات مع SyncFields
- [x] تحديث schemaVersion ومعالج الترقية
- [x] إنشاء DAO شامل مع جميع العمليات
- [x] إنشاء Repository مع منطق الأعمال
- [x] نماذج البيانات والـ enums
- [x] أذونات الإشعارات في Android
- [x] مكتبات الإشعارات في pubspec.yaml
- [x] خدمة الإشعارات المحلية الشاملة
- [x] تحديث مقدمي الخدمات
- [x] تحديث شاشة الملاحظات بالكامل

### ⚠️ ملاحظات مهمة:
1. **إعادة التوليد:** يجب تشغيل `build_runner` لتوليد ملفات الـ DAO
2. **الأذونات:** التطبيق سيطلب أذونات الإشعارات عند التشغيل
3. **البيانات:** سيتم إنشاء جدول التنبيهات تلقائياً عند أول تشغيل
4. **المزامنة:** التنبيهات تتكامل مع نظام المزامنة الموجود

## 🎯 الميزات البارزة

### 1. نظام أولويات ذكي
- تلقائي حسب نوع التنبيه
- ترتيب بصري في القوائم
- إشعارات مخصصة حسب الأولوية

### 2. إدارة النوبات
- دعم النوبات الثلاث + "الكل"
- فلترة تلقائية للنوبة الحالية
- جدولة التنبيهات حسب النوبة

### 3. تنبيهات ذكية منتهية الصلاحية
- تتبع تلقائي لانتهاء الصلاحية
- تنبيهات مرئية في الواجهة
- تنظيف تلقائي للتنبيهات القديمة

### 4. بحث وفلترة متقدمة
- بحث نصي في العناوين والمحتوى
- فلترة متعددة الأبعاد
- حفظ حالة الفلاتر

### 5. إحصائيات مباشرة
- تحديث تلقائي مع تغيير البيانات
- رؤى بصرية سهلة الفهم
- إحصائيات مخصصة حسب المعايير

## 🚨 استكشاف الأخطاء

### مشاكل شائعة وحلولها:

1. **خطأ في build_runner:**
```bash
flutter packages pub run build_runner clean
flutter packages pub run build_runner build --delete-conflicting-outputs
```

2. **مشكلة في الأذونات:**
- تأكد من إضافة الأذونات في AndroidManifest.xml
- اختبر على جهاز حقيقي وليس محاكي

3. **عدم ظهور الإشعارات:**
- تحقق من إعدادات النظام
- استخدم دالة `showTestNotification()` للاختبار

4. **مشاكل في قاعدة البيانات:**
- تأكد من تحديث schemaVersion
- امسح بيانات التطبيق وأعد التشغيل

## 📞 الدعم الفني

النظام جاهز للاستخدام الفوري مع دعم كامل للغة العربية وRTL. جميع الملفات موثقة بالعربية مع تعليقات شاملة لسهولة الصيانة والتطوير المستقبلي.

**تاريخ التنفيذ:** أكتوبر 2025  
**الإصدار:** 1.0  
**الحالة:** مكتمل ✅