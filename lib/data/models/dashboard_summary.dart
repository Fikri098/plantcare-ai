import 'monitoring_record.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.modulesInstalled,
    required this.modulesEnabled,
    required this.plantsCount,
    required this.diagnosesCount,
    required this.exportsCount,
    required this.upcomingMonitoring,
    this.lastActivityText,
    this.lastActivityAt,
  });

  final int modulesInstalled;
  final int modulesEnabled;
  final int plantsCount;
  final int diagnosesCount;
  final int exportsCount;
  final List<MonitoringRecord> upcomingMonitoring;
  final String? lastActivityText;
  final DateTime? lastActivityAt;

  bool get hasModules => modulesInstalled > 0;

  static const DashboardSummary empty = DashboardSummary(
    modulesInstalled: 0,
    modulesEnabled: 0,
    plantsCount: 0,
    diagnosesCount: 0,
    exportsCount: 0,
    upcomingMonitoring: [],
  );
}
