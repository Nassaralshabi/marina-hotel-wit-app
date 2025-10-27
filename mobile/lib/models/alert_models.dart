import 'package:flutter/material.dart';

/// تعداد مستويات الأولوية للتنبيهات
enum AlertPriority {
  /// أولوية عالية - تتطلب انتباه فوري
  high('high', 'عالية', Colors.red, Icons.priority_high),
  
  /// أولوية متوسطة - مهمة لكن ليست عاجلة
  medium('medium', 'متوسطة', Colors.orange, Icons.remove),
  
  /// أولوية منخفضة - معلومات عامة
  low('low', 'منخفضة', Colors.green, Icons.keyboard_arrow_down);

  const AlertPriority(this.value, this.displayName, this.color, this.icon);
  
  final String value;
  final String displayName;
  final Color color;
  final IconData icon;
}

/// تعداد أنواع التنبيهات
enum AlertType {
  /// تنبيهات عامة - معلومات عامة للفندق
  general('general', 'عام', Icons.info, Colors.blue),
  
  /// تنبيهات الصيانة - متعلقة بصيانة المرافق
  maintenance('maintenance', 'صيانة', Icons.build, Colors.orange),
  
  /// تنبيهات النظام - متعلقة بالأنظمة التقنية
  system('system', 'نظام', Icons.computer, Colors.purple),
  
  /// تنبيهات الأمان - متعلقة بالأمن والسلامة
  security('security', 'أمان', Icons.security, Colors.red),
  
  /// تنبيهات الضيوف - متعلقة بخدمة الضيوف
  guest('guest', 'ضيوف', Icons.person, Colors.green),
  
  /// تنبيهات طارئة - حالات الطوارئ
  emergency('emergency', 'طوارئ', Icons.emergency, Colors.red),
  
  /// تنبيهات التدريب - تدريب الموظفين
  training('training', 'تدريب', Icons.school, Colors.indigo),
  
  /// تنبيهات الإدارة - قرارات إدارية
  management('management', 'إدارة', Icons.business_center, Colors.teal);

  const AlertType(this.value, this.displayName, this.icon, this.color);
  
  final String value;
  final String displayName;
  final IconData icon;
  final Color color;
}

/// تعداد النوبات المستهدفة
enum TargetShift {
  /// النوبة الصباحية (6:00 - 14:00)
  morning('morning', 'صباحي', Icons.wb_sunny, Colors.yellow.shade700, '6:00 - 14:00'),
  
  /// النوبة المسائية (14:00 - 22:00)
  evening('evening', 'مسائي', Icons.wb_twilight, Colors.orange.shade700, '14:00 - 22:00'),
  
  /// النوبة الليلية (22:00 - 6:00)
  night('night', 'ليلي', Icons.nights_stay, Colors.indigo, '22:00 - 6:00'),
  
  /// جميع النوبات
  all('all', 'جميع النوبات', Icons.access_time, Colors.purple, '24/7');

  const TargetShift(this.value, this.displayName, this.icon, this.color, this.timeRange);
  
  final String value;
  final String displayName;
  final IconData icon;
  final Color color;
  final String timeRange;
}

/// تعداد حالات التنبيه
enum AlertStatus {
  /// نشط - التنبيه مفعل وظاهر
  active('active', 'نشط', Colors.green, Icons.check_circle),
  
  /// غير نشط - التنبيه معطل
  inactive('inactive', 'غير نشط', Colors.grey, Icons.pause_circle),
  
  /// مكتمل - تم التعامل مع التنبيه
  completed('completed', 'مكتمل', Colors.blue, Icons.check_circle_outline),
  
  /// منتهي الصلاحية - انتهت مدة التنبيه
  expired('expired', 'منتهي الصلاحية', Colors.red, Icons.schedule);

  const AlertStatus(this.value, this.displayName, this.color, this.icon);
  
  final String value;
  final String displayName;
  final Color color;
  final IconData icon;
}

/// امتدادات لـ AlertPriority
extension AlertPriorityExtension on AlertPriority {
  /// تحويل من String إلى AlertPriority
  static AlertPriority fromString(String value) {
    return AlertPriority.values.firstWhere(
      (priority) => priority.value == value,
      orElse: () => AlertPriority.medium,
    );
  }
  
  /// الحصول على قائمة جميع الأولويات مرتبة حسب الأهمية
  static List<AlertPriority> get orderedByImportance => [
    AlertPriority.high,
    AlertPriority.medium,
    AlertPriority.low,
  ];
  
  /// الحصول على الأولوية التالية (للتصعيد)
  AlertPriority? get nextHigher {
    switch (this) {
      case AlertPriority.low:
        return AlertPriority.medium;
      case AlertPriority.medium:
        return AlertPriority.high;
      case AlertPriority.high:
        return null; // أعلى أولوية
    }
  }
  
  /// الحصول على الأولوية الأقل (للتخفيض)
  AlertPriority? get nextLower {
    switch (this) {
      case AlertPriority.high:
        return AlertPriority.medium;
      case AlertPriority.medium:
        return AlertPriority.low;
      case AlertPriority.low:
        return null; // أقل أولوية
    }
  }
  
  /// هل الأولوية عالية؟
  bool get isHigh => this == AlertPriority.high;
  
  /// هل الأولوية عادية أو منخفضة؟
  bool get isNormalOrLow => this == AlertPriority.medium || this == AlertPriority.low;
  
  /// الحصول على رقم الأولوية (للترتيب)
  int get sortOrder {
    switch (this) {
      case AlertPriority.high:
        return 1;
      case AlertPriority.medium:
        return 2;
      case AlertPriority.low:
        return 3;
    }
  }
}

/// امتدادات لـ AlertType
extension AlertTypeExtension on AlertType {
  /// تحويل من String إلى AlertType
  static AlertType fromString(String value) {
    return AlertType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => AlertType.general,
    );
  }
  
  /// أنواع التنبيهات الحرجة
  static List<AlertType> get criticalTypes => [
    AlertType.emergency,
    AlertType.security,
    AlertType.system,
  ];
  
  /// أنواع التنبيهات التشغيلية
  static List<AlertType> get operationalTypes => [
    AlertType.maintenance,
    AlertType.guest,
    AlertType.management,
  ];
  
  /// أنواع التنبيهات المعلوماتية
  static List<AlertType> get informationalTypes => [
    AlertType.general,
    AlertType.training,
  ];
  
  /// هل النوع حرج؟
  bool get isCritical => AlertTypeExtension.criticalTypes.contains(this);
  
  /// هل النوع تشغيلي؟
  bool get isOperational => AlertTypeExtension.operationalTypes.contains(this);
  
  /// هل النوع معلوماتي؟
  bool get isInformational => AlertTypeExtension.informationalTypes.contains(this);
  
  /// الأولوية المقترحة لهذا النوع من التنبيهات
  AlertPriority get suggestedPriority {
    switch (this) {
      case AlertType.emergency:
      case AlertType.security:
        return AlertPriority.high;
      case AlertType.system:
      case AlertType.maintenance:
      case AlertType.guest:
        return AlertPriority.medium;
      case AlertType.general:
      case AlertType.training:
      case AlertType.management:
        return AlertPriority.low;
    }
  }
}

/// امتدادات لـ TargetShift
extension TargetShiftExtension on TargetShift {
  /// تحويل من String إلى TargetShift
  static TargetShift fromString(String value) {
    return TargetShift.values.firstWhere(
      (shift) => shift.value == value,
      orElse: () => TargetShift.all,
    );
  }
  
  /// الحصول على النوبة الحالية بناء على الوقت
  static TargetShift get current {
    final now = DateTime.now();
    final hour = now.hour;
    
    if (hour >= 6 && hour < 14) {
      return TargetShift.morning;
    } else if (hour >= 14 && hour < 22) {
      return TargetShift.evening;
    } else {
      return TargetShift.night;
    }
  }
  
  /// الحصول على النوبة التالية
  TargetShift get next {
    switch (this) {
      case TargetShift.morning:
        return TargetShift.evening;
      case TargetShift.evening:
        return TargetShift.night;
      case TargetShift.night:
        return TargetShift.morning;
      case TargetShift.all:
        return TargetShift.all;
    }
  }
  
  /// الحصول على النوبة السابقة
  TargetShift get previous {
    switch (this) {
      case TargetShift.morning:
        return TargetShift.night;
      case TargetShift.evening:
        return TargetShift.morning;
      case TargetShift.night:
        return TargetShift.evening;
      case TargetShift.all:
        return TargetShift.all;
    }
  }
  
  /// هل هذه النوبة نشطة الآن؟
  bool get isCurrentShift => this == TargetShift.current || this == TargetShift.all;
  
  /// النوبات المطبقة (إذا كانت all فترجع جميع النوبات، وإلا ترجع النوبة المحددة)
  List<TargetShift> get applicableShifts {
    if (this == TargetShift.all) {
      return [TargetShift.morning, TargetShift.evening, TargetShift.night];
    }
    return [this];
  }
}

/// امتدادات لـ AlertStatus
extension AlertStatusExtension on AlertStatus {
  /// تحويل من String إلى AlertStatus
  static AlertStatus fromString(String value) {
    return AlertStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => AlertStatus.active,
    );
  }
  
  /// هل الحالة نشطة؟
  bool get isActive => this == AlertStatus.active;
  
  /// هل الحالة مكتملة؟
  bool get isCompleted => this == AlertStatus.completed;
  
  /// هل الحالة منتهية الصلاحية؟
  bool get isExpired => this == AlertStatus.expired;
  
  /// هل الحالة غير نشطة؟
  bool get isInactive => this == AlertStatus.inactive;
}

/// نموذج بيانات مبسط للتنبيه
class AlertModel {
  final int id;
  final String title;
  final String content;
  final AlertPriority priority;
  final AlertType alertType;
  final TargetShift targetShift;
  final bool isRead;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final String createdBy;

  const AlertModel({
    required this.id,
    required this.title,
    required this.content,
    required this.priority,
    required this.alertType,
    required this.targetShift,
    required this.isRead,
    required this.isActive,
    required this.createdAt,
    this.expiresAt,
    required this.createdBy,
  });

  /// تحويل من Drift Alert إلى AlertModel
  factory AlertModel.fromDrift(dynamic driftAlert) {
    return AlertModel(
      id: driftAlert.id,
      title: driftAlert.title,
      content: driftAlert.content,
      priority: AlertPriorityExtension.fromString(driftAlert.priority),
      alertType: AlertTypeExtension.fromString(driftAlert.alertType),
      targetShift: TargetShiftExtension.fromString(driftAlert.targetShift),
      isRead: driftAlert.isRead == 1,
      isActive: driftAlert.isActive == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(driftAlert.createdAt),
      expiresAt: driftAlert.expiresAt != null 
          ? DateTime.fromMillisecondsSinceEpoch(driftAlert.expiresAt!) 
          : null,
      createdBy: driftAlert.createdBy,
    );
  }

  /// هل التنبيه منتهي الصلاحية؟
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// هل التنبيه سينتهي خلال المدة المحددة؟
  bool willExpireWithin(Duration duration) {
    if (expiresAt == null) return false;
    final cutoff = DateTime.now().add(duration);
    return expiresAt!.isBefore(cutoff) && expiresAt!.isAfter(DateTime.now());
  }

  /// الحالة المحسوبة للتنبيه
  AlertStatus get computedStatus {
    if (isExpired) return AlertStatus.expired;
    if (!isActive) return AlertStatus.inactive;
    return AlertStatus.active;
  }

  /// نسخة معدلة من التنبيه
  AlertModel copyWith({
    int? id,
    String? title,
    String? content,
    AlertPriority? priority,
    AlertType? alertType,
    TargetShift? targetShift,
    bool? isRead,
    bool? isActive,
    DateTime? createdAt,
    DateTime? expiresAt,
    String? createdBy,
    bool clearExpiry = false,
  }) {
    return AlertModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      priority: priority ?? this.priority,
      alertType: alertType ?? this.alertType,
      targetShift: targetShift ?? this.targetShift,
      isRead: isRead ?? this.isRead,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: clearExpiry ? null : (expiresAt ?? this.expiresAt),
      createdBy: createdBy ?? this.createdBy,
    );
  }

  @override
  String toString() {
    return 'AlertModel(id: $id, title: $title, priority: ${priority.displayName}, type: ${alertType.displayName})';
  }
}

/// فئة مساعدة لإنشاء تنبيهات سريعة
class AlertBuilder {
  String? _title;
  String? _content;
  AlertPriority _priority = AlertPriority.medium;
  AlertType _type = AlertType.general;
  TargetShift _shift = TargetShift.all;
  DateTime? _expiresAt;
  String _createdBy = 'system';

  AlertBuilder title(String title) {
    _title = title;
    return this;
  }

  AlertBuilder content(String content) {
    _content = content;
    return this;
  }

  AlertBuilder priority(AlertPriority priority) {
    _priority = priority;
    return this;
  }

  AlertBuilder type(AlertType type) {
    _type = type;
    return this;
  }

  AlertBuilder targetShift(TargetShift shift) {
    _shift = shift;
    return this;
  }

  AlertBuilder expiresIn(Duration duration) {
    _expiresAt = DateTime.now().add(duration);
    return this;
  }

  AlertBuilder expiresAt(DateTime dateTime) {
    _expiresAt = dateTime;
    return this;
  }

  AlertBuilder createdBy(String creator) {
    _createdBy = creator;
    return this;
  }

  /// بناء التنبيه (لإرساله إلى Repository)
  Map<String, dynamic> build() {
    if (_title == null || _content == null) {
      throw ArgumentError('العنوان والمحتوى مطلوبان لإنشاء التنبيه');
    }

    return {
      'title': _title!,
      'content': _content!,
      'priority': _priority.value,
      'alertType': _type.value,
      'targetShift': _shift.value,
      'expiresAt': _expiresAt,
      'createdBy': _createdBy,
    };
  }
}

/// أمثلة تنبيهات جاهزة
class AlertTemplates {
  /// تنبيه صيانة
  static AlertBuilder maintenance(String equipment) => AlertBuilder()
    .title('صيانة $equipment')
    .type(AlertType.maintenance)
    .priority(AlertPriority.medium)
    .targetShift(TargetShift.all);

  /// تنبيه طوارئ
  static AlertBuilder emergency(String situation) => AlertBuilder()
    .title('حالة طوارئ: $situation')
    .type(AlertType.emergency)
    .priority(AlertPriority.high)
    .targetShift(TargetShift.all);

  /// تنبيه نظام
  static AlertBuilder system(String systemName) => AlertBuilder()
    .title('تحديث نظام $systemName')
    .type(AlertType.system)
    .priority(AlertPriority.medium)
    .targetShift(TargetShift.all);

  /// تنبيه ضيوف
  static AlertBuilder guestService(String guestInfo) => AlertBuilder()
    .title('خدمة ضيوف: $guestInfo')
    .type(AlertType.guest)
    .priority(AlertPriority.medium);

  /// تنبيه تدريب
  static AlertBuilder training(String topic) => AlertBuilder()
    .title('تدريب: $topic')
    .type(AlertType.training)
    .priority(AlertPriority.low)
    .targetShift(TargetShift.all);
}