import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../components/app_scaffold.dart';
import '../../services/sync_service.dart';
import '../../services/providers.dart';
import '../../services/repositories/alerts_repository.dart';
import '../../services/notification_service.dart';
import '../../models/alert_models.dart';
import '../../utils/time.dart';

/// شاشة إدارة التنبيهات العامة - نسخة محدثة مع قاعدة البيانات
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedFilter = 'all';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // فلاتر النوبات والأولوية
  TargetShift? _selectedShift;
  AlertPriority? _selectedPriority;
  AlertType? _selectedType;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _initializeNotifications();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// تهيئة خدمة الإشعارات
  void _initializeNotifications() async {
    final notificationService = ref.read(notificationServiceProvider);
    await notificationService.initialize();
    await notificationService.requestPermissions();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'التنبيهات العامة',
      actions: [
        // زر المزامنة
        IconButton(
          onPressed: () => ref.read(syncServiceProvider).runSync(),
          icon: const Icon(Icons.sync),
          tooltip: 'مزامنة',
        ),
        // زر الفلاتر
        IconButton(
          onPressed: () => _showFilterDialog(context),
          icon: const Icon(Icons.filter_list),
          tooltip: 'فلترة',
        ),
        // زر الإشعار التجريبي
        IconButton(
          onPressed: _showTestNotification,
          icon: const Icon(Icons.notifications_active),
          tooltip: 'إشعار تجريبي',
        ),
        // زر إضافة تنبيه
        IconButton(
          onPressed: () => _showAddAlertDialog(context),
          icon: const Icon(Icons.add),
          tooltip: 'إضافة تنبيه',
        ),
      ],
      body: Column(
        children: [
          // شريط البحث
          _buildSearchBar(),
          
          // إحصائيات التنبيهات
          _buildAlertsStats(),
          
          const SizedBox(height: 16),
          
          // أشرطة التبويب
          _buildTabBar(),
          
          // قائمة التنبيهات
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAlertsTab('all'),
                _buildAlertsTab('unread'),
                _buildAlertsTab('high_priority'),
                _buildAlertsTab('current_shift'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// شريط البحث
  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        textDirection: TextDirection.rtl,
        decoration: InputDecoration(
          hintText: 'البحث في التنبيهات...',
          hintTextDirection: TextDirection.rtl,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceVariant,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  /// إحصائيات التنبيهات
  Widget _buildAlertsStats() {
    return Consumer(
      builder: (context, ref, child) {
        final statsAsync = ref.watch(alertsStatsProvider);
        
        return statsAsync.when(
          data: (stats) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade50, Colors.blue.shade100],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.analytics, color: Colors.blue, size: 24),
                    SizedBox(width: 8),
                    Text(
                      'إحصائيات التنبيهات',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _buildStatChip('الإجمالي', stats.total, Colors.blue)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildStatChip('غير مقروءة', stats.unread, Colors.orange)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildStatChip('أولوية عالية', stats.highPriority, Colors.red)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildStatChip('نشطة', stats.active, Colors.green)),
                  ],
                ),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text('خطأ في تحميل الإحصائيات: $error'),
          ),
        );
      },
    );
  }

  /// خلية الإحصائية
  Widget _buildStatChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// أشرطة التبويب
  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(25),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          color: Theme.of(context).colorScheme.primary,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Theme.of(context).colorScheme.onPrimary,
        unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'الكل'),
          Tab(text: 'غير مقروءة'),
          Tab(text: 'عالية الأولوية'),
          Tab(text: 'النوبة الحالية'),
        ],
      ),
    );
  }

  /// تبويب التنبيهات
  Widget _buildAlertsTab(String tabType) {
    return Consumer(
      builder: (context, ref, child) {
        // تحديد المتغيرات للاستعلام حسب نوع التبويب
        String? priority;
        bool? isRead;
        String? targetShift;

        switch (tabType) {
          case 'unread':
            isRead = false;
            break;
          case 'high_priority':
            priority = 'high';
            break;
          case 'current_shift':
            targetShift = TargetShiftExtension.current.value;
            break;
        }

        // مراقبة التنبيهات
        return ref.watch(alertsListProvider).when(
          data: (alerts) {
            // تطبيق الفلاتر
            var filteredAlerts = alerts.where((alert) {
              // فلتر البحث
              if (_searchQuery.isNotEmpty) {
                final query = _searchQuery.toLowerCase();
                if (!alert.title.toLowerCase().contains(query) &&
                    !alert.content.toLowerCase().contains(query)) {
                  return false;
                }
              }

              // فلاتر التبويب
              if (priority != null && alert.priority != priority) return false;
              if (isRead != null && (alert.isRead == 1) != isRead) return false;
              if (targetShift != null && 
                  alert.targetShift != targetShift && 
                  alert.targetShift != 'all') return false;

              // فلاتر الاختيارية
              if (_selectedShift != null && 
                  alert.targetShift != _selectedShift!.value &&
                  alert.targetShift != 'all') return false;
              if (_selectedPriority != null && 
                  alert.priority != _selectedPriority!.value) return false;
              if (_selectedType != null && 
                  alert.alertType != _selectedType!.value) return false;

              return true;
            }).toList();

            // ترتيب التنبيهات
            filteredAlerts.sort((a, b) {
              // غير المقروءة أولاً
              if (a.isRead != b.isRead) {
                return a.isRead.compareTo(b.isRead);
              }
              // الأولوية العالية أولاً
              final aPriority = AlertPriorityExtension.fromString(a.priority);
              final bPriority = AlertPriorityExtension.fromString(b.priority);
              if (aPriority != bPriority) {
                return aPriority.sortOrder.compareTo(bPriority.sortOrder);
              }
              // الأحدث أولاً
              return b.createdAt.compareTo(a.createdAt);
            });

            return _buildAlertsList(filteredAlerts);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
                const SizedBox(height: 16),
                Text('خطأ في تحميل التنبيهات: $error'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(alertsListProvider),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// قائمة التنبيهات
  Widget _buildAlertsList(List<dynamic> alerts) {
    if (alerts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('لا توجد تنبيهات', style: TextStyle(fontSize: 18)),
            SizedBox(height: 8),
            Text('يمكنك إضافة تنبيه جديد بالضغط على زر +', 
                 style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: alerts.length,
      itemBuilder: (context, index) {
        final alert = alerts[index];
        return _buildAlertCard(context, alert);
      },
    );
  }

  /// بطاقة التنبيه
  Widget _buildAlertCard(BuildContext context, dynamic alert) {
    final alertModel = AlertModel.fromDrift(alert);
    final priorityColor = alertModel.priority.color;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: alertModel.isRead ? 1 : 3,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(
            right: BorderSide(color: priorityColor, width: 4),
          ),
          color: alertModel.isRead 
              ? Colors.grey.shade50 
              : Colors.white,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // رأس التنبيه
              Row(
                children: [
                  Expanded(
                    child: Text(
                      alertModel.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: alertModel.isRead ? Colors.grey : Colors.black,
                      ),
                    ),
                  ),
                  _buildPriorityBadge(alertModel.priority),
                  const SizedBox(width: 8),
                  _buildTypeBadge(alertModel.alertType),
                  const SizedBox(width: 8),
                  _buildShiftBadge(alertModel.targetShift),
                ],
              ),
              
              const SizedBox(height: 8),
              
              // محتوى التنبيه
              Text(
                alertModel.content,
                style: TextStyle(
                  fontSize: 14,
                  color: alertModel.isRead ? Colors.grey : Colors.black87,
                  height: 1.4,
                ),
              ),
              
              const SizedBox(height: 12),
              
              // تفاصيل إضافية
              Row(
                children: [
                  Icon(Icons.access_time, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(alertModel.createdAt),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  if (alertModel.expiresAt != null) ...[
                    const SizedBox(width: 12),
                    Icon(
                      alertModel.isExpired ? Icons.schedule_outlined : Icons.schedule,
                      size: 14, 
                      color: alertModel.isExpired ? Colors.red : Colors.orange
                    ),
                    const SizedBox(width: 4),
                    Text(
                      alertModel.isExpired 
                          ? 'انتهت الصلاحية' 
                          : 'ينتهي: ${_formatDate(alertModel.expiresAt!)}',
                      style: TextStyle(
                        fontSize: 12, 
                        color: alertModel.isExpired ? Colors.red : Colors.orange
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    'بواسطة: ${alertModel.createdBy}',
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  if (!alertModel.isRead) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: priorityColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              
              const SizedBox(height: 12),
              
              // أزرار العمليات
              Row(
                children: [
                  if (!alertModel.isRead)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _markAsRead(alertModel.id),
                        icon: const Icon(Icons.visibility, size: 16),
                        label: const Text('مقروء'),
                      ),
                    ),
                  if (!alertModel.isRead) const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showEditAlertDialog(context, alertModel),
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('تعديل'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _showAlertNotification(alertModel),
                    icon: const Icon(Icons.notifications, size: 16),
                    label: const Text('إشعار'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(color: Colors.blue),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => _deleteAlert(context, alertModel.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: const Icon(Icons.delete, size: 16),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// شارة الأولوية
  Widget _buildPriorityBadge(AlertPriority priority) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: priority.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: priority.color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(priority.icon, size: 12, color: priority.color),
          const SizedBox(width: 2),
          Text(
            priority.displayName,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: priority.color,
            ),
          ),
        ],
      ),
    );
  }

  /// شارة نوع التنبيه
  Widget _buildTypeBadge(AlertType type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: type.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: type.color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(type.icon, size: 10, color: type.color),
          const SizedBox(width: 2),
          Text(
            type.displayName,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.bold,
              color: type.color,
            ),
          ),
        ],
      ),
    );
  }

  /// شارة النوبة
  Widget _buildShiftBadge(TargetShift shiftType) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: shiftType.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: shiftType.color.withOpacity(0.5)),
      ),
      child: Text(
        shiftType.displayName,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: shiftType.color,
        ),
      ),
    );
  }

  // ======================== العمليات ========================

  /// وضع علامة مقروء
  void _markAsRead(int alertId) async {
    try {
      final repo = ref.read(alertsRepoProvider);
      final success = await repo.markAsRead(alertId);
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم وضع علامة مقروء')),
        );
        // إعادة تحديث القائمة
        ref.refresh(alertsListProvider);
      } else {
        throw Exception('فشل في تحديث حالة القراءة');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e')),
      );
    }
  }

  /// حذف التنبيه
  void _deleteAlert(BuildContext context, int alertId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف التنبيه'),
        content: const Text('هل تريد حذف هذا التنبيه؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final repo = ref.read(alertsRepoProvider);
                final success = await repo.delete(alertId);
                
                Navigator.pop(context);
                
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حذف التنبيه')),
                  );
                  ref.refresh(alertsListProvider);
                } else {
                  throw Exception('فشل في حذف التنبيه');
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('خطأ: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  /// عرض إشعار للتنبيه
  void _showAlertNotification(AlertModel alert) async {
    try {
      final notificationService = ref.read(notificationServiceProvider);
      final success = await notificationService.showAlertNotification(alert);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'تم عرض الإشعار' : 'فشل في عرض الإشعار'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e')),
      );
    }
  }

  /// عرض إشعار تجريبي
  void _showTestNotification() async {
    try {
      final notificationService = ref.read(notificationServiceProvider);
      final success = await notificationService.showTestNotification();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'تم عرض الإشعار التجريبي' : 'فشل في عرض الإشعار'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e')),
      );
    }
  }

  /// حوار إضافة تنبيه جديد
  void _showAddAlertDialog(BuildContext context) {
    _showAlertDialog(context, null);
  }

  /// حوار تعديل تنبيه
  void _showEditAlertDialog(BuildContext context, AlertModel alert) {
    _showAlertDialog(context, alert);
  }

  /// حوار التنبيه (إضافة/تعديل)
  void _showAlertDialog(BuildContext context, AlertModel? alert) {
    final titleController = TextEditingController(text: alert?.title ?? '');
    final contentController = TextEditingController(text: alert?.content ?? '');
    AlertPriority priority = alert?.priority ?? AlertPriority.medium;
    AlertType alertType = alert?.alertType ?? AlertType.general;
    TargetShift targetShift = alert?.targetShift ?? TargetShift.all;
    DateTime? expiresAt = alert?.expiresAt;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(alert == null ? 'إضافة تنبيه جديد' : 'تعديل التنبيه'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // عنوان التنبيه
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'عنوان التنبيه*',
                        border: OutlineInputBorder(),
                        hintText: 'اكتب عنوان التنبيه',
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // محتوى التنبيه
                    TextField(
                      controller: contentController,
                      decoration: const InputDecoration(
                        labelText: 'محتوى التنبيه*',
                        border: OutlineInputBorder(),
                        hintText: 'اكتب محتوى التنبيه التفصيلي',
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    
                    // الأولوية
                    DropdownButtonFormField<AlertPriority>(
                      value: priority,
                      decoration: const InputDecoration(
                        labelText: 'الأولوية',
                        border: OutlineInputBorder(),
                      ),
                      items: AlertPriority.values.map((p) => 
                        DropdownMenuItem(
                          value: p,
                          child: Row(
                            children: [
                              Icon(p.icon, color: p.color, size: 16),
                              const SizedBox(width: 8),
                              Text(p.displayName),
                            ],
                          ),
                        ),
                      ).toList(),
                      onChanged: (value) => setState(() => priority = value ?? priority),
                    ),
                    const SizedBox(height: 12),
                    
                    // نوع التنبيه
                    DropdownButtonFormField<AlertType>(
                      value: alertType,
                      decoration: const InputDecoration(
                        labelText: 'نوع التنبيه',
                        border: OutlineInputBorder(),
                      ),
                      items: AlertType.values.map((t) => 
                        DropdownMenuItem(
                          value: t,
                          child: Row(
                            children: [
                              Icon(t.icon, color: t.color, size: 16),
                              const SizedBox(width: 8),
                              Text(t.displayName),
                            ],
                          ),
                        ),
                      ).toList(),
                      onChanged: (value) => setState(() => alertType = value ?? alertType),
                    ),
                    const SizedBox(height: 12),
                    
                    // النوبة المستهدفة
                    DropdownButtonFormField<TargetShift>(
                      value: targetShift,
                      decoration: const InputDecoration(
                        labelText: 'النوبة المستهدفة',
                        border: OutlineInputBorder(),
                      ),
                      items: TargetShift.values.map((s) => 
                        DropdownMenuItem(
                          value: s,
                          child: Row(
                            children: [
                              Icon(s.icon, color: s.color, size: 16),
                              const SizedBox(width: 8),
                              Text(s.displayName),
                              const SizedBox(width: 4),
                              Text('(${s.timeRange})', 
                                   style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            ],
                          ),
                        ),
                      ).toList(),
                      onChanged: (value) => setState(() => targetShift = value ?? targetShift),
                    ),
                    const SizedBox(height: 12),
                    
                    // تاريخ انتهاء الصلاحية
                    ListTile(
                      leading: const Icon(Icons.schedule),
                      title: const Text('تاريخ انتهاء الصلاحية'),
                      subtitle: Text(
                        expiresAt != null 
                            ? _formatDate(expiresAt!) 
                            : 'غير محدد',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (expiresAt != null)
                            IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() => expiresAt = null),
                            ),
                          IconButton(
                            icon: const Icon(Icons.calendar_today),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: expiresAt ?? DateTime.now().add(const Duration(days: 7)),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                              );
                              if (date != null) {
                                setState(() => expiresAt = date);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () => _saveAlert(
                  context,
                  alert,
                  titleController.text,
                  contentController.text,
                  priority,
                  alertType,
                  targetShift,
                  expiresAt,
                ),
                child: Text(alert == null ? 'إضافة' : 'تحديث'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// حفظ التنبيه
  void _saveAlert(
    BuildContext context,
    AlertModel? existingAlert,
    String title,
    String content,
    AlertPriority priority,
    AlertType alertType,
    TargetShift targetShift,
    DateTime? expiresAt,
  ) async {
    if (title.trim().isEmpty || content.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تعبئة العنوان والمحتوى')),
      );
      return;
    }

    try {
      final repo = ref.read(alertsRepoProvider);
      
      if (existingAlert == null) {
        // إضافة تنبيه جديد
        await repo.create(
          title: title.trim(),
          content: content.trim(),
          priority: priority.value,
          alertType: alertType.value,
          targetShift: targetShift.value,
          expiresAt: expiresAt,
          createdBy: 'user', // TODO: استخدام المستخدم الحالي
        );
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إضافة التنبيه بنجاح')),
        );
      } else {
        // تحديث التنبيه الموجود
        final success = await repo.update(
          existingAlert.id,
          title: title.trim(),
          content: content.trim(),
          priority: priority.value,
          alertType: alertType.value,
          targetShift: targetShift.value,
          expiresAt: expiresAt,
        );
        
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم تحديث التنبيه بنجاح')),
          );
        } else {
          throw Exception('فشل في تحديث التنبيه');
        }
      }
      
      Navigator.pop(context);
      ref.refresh(alertsListProvider);
      ref.refresh(alertsStatsProvider);
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ: $e')),
      );
    }
  }

  /// حوار الفلاتر
  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('فلترة التنبيهات'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // فلتر النوبة
                DropdownButtonFormField<TargetShift?>(
                  value: _selectedShift,
                  decoration: const InputDecoration(
                    labelText: 'النوبة',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<TargetShift?>(
                      value: null,
                      child: Text('جميع النوبات'),
                    ),
                    ...TargetShift.values.map((s) => 
                      DropdownMenuItem(
                        value: s,
                        child: Text(s.displayName),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _selectedShift = value),
                ),
                const SizedBox(height: 12),
                
                // فلتر الأولوية
                DropdownButtonFormField<AlertPriority?>(
                  value: _selectedPriority,
                  decoration: const InputDecoration(
                    labelText: 'الأولوية',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<AlertPriority?>(
                      value: null,
                      child: Text('جميع الأولويات'),
                    ),
                    ...AlertPriority.values.map((p) => 
                      DropdownMenuItem(
                        value: p,
                        child: Text(p.displayName),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _selectedPriority = value),
                ),
                const SizedBox(height: 12),
                
                // فلتر النوع
                DropdownButtonFormField<AlertType?>(
                  value: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'نوع التنبيه',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<AlertType?>(
                      value: null,
                      child: Text('جميع الأنواع'),
                    ),
                    ...AlertType.values.map((t) => 
                      DropdownMenuItem(
                        value: t,
                        child: Text(t.displayName),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _selectedType = value),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedShift = null;
                    _selectedPriority = null;
                    _selectedType = null;
                  });
                  this.setState(() {});
                  Navigator.pop(context);
                },
                child: const Text('مسح الفلاتر'),
              ),
              ElevatedButton(
                onPressed: () {
                  this.setState(() {});
                  Navigator.pop(context);
                },
                child: const Text('تطبيق'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// تنسيق التاريخ
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}