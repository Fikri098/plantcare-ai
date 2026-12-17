import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../data/models/dashboard_summary.dart';

final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final modules = ref.watch(moduleRepositoryProvider);
  final plants = ref.watch(plantRepositoryProvider);
  final diagnoses = ref.watch(diagnosisRepositoryProvider);
  final pdfs = ref.watch(pdfRepositoryProvider);
  final monitoring = ref.watch(monitoringRepositoryProvider);
  final care = ref.watch(careRepositoryProvider);

  final moduleList = await modules.all();
  final enabled = moduleList.where((m) => m.enabled).length;
  final upcoming = await monitoring.upcoming(limit: 5);
  final lastDiagnosis = await diagnoses.latest();
  final lastCare = await care.latest();

  String? activityText;
  DateTime? activityAt;
  if (lastDiagnosis != null) {
    activityText = 'Diagnosis terakhir: ${lastDiagnosis.displayLabel}';
    activityAt = lastDiagnosis.timestamp;
  }
  if (lastCare != null && (activityAt == null || lastCare.performedAt.isAfter(activityAt))) {
    activityText = 'Perawatan terakhir: ${lastCare.actionType}';
    activityAt = lastCare.performedAt;
  }

  return DashboardSummary(
    modulesInstalled: moduleList.length,
    modulesEnabled: enabled,
    plantsCount: await plants.count(),
    diagnosesCount: await diagnoses.count(),
    exportsCount: await pdfs.count(),
    upcomingMonitoring: upcoming,
    lastActivityText: activityText,
    lastActivityAt: activityAt,
  );
});
