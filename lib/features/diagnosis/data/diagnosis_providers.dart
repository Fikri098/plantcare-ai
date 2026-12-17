import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/di/providers.dart';
import '../../../data/models/installed_module.dart';
import '../../../services/diagnosis_service.dart';

final selectedDiagnosisModuleProvider = StateProvider<InstalledModule?>((ref) => null);
final pickedDiagnosisImageProvider = StateProvider<Uint8List?>((ref) => null);
final pickedDiagnosisImageNameProvider = StateProvider<String?>((ref) => null);

class DiagnosisController extends AsyncNotifier<DiagnosisOutcome?> {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<DiagnosisOutcome?> build() async => null;

  Future<void> pickImage(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 95,
      maxWidth: 2048,
      maxHeight: 2048,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    ref.read(pickedDiagnosisImageProvider.notifier).state = bytes;
    ref.read(pickedDiagnosisImageNameProvider.notifier).state = file.name;
    state = const AsyncData(null);
  }

  void clearImage() {
    ref.read(pickedDiagnosisImageProvider.notifier).state = null;
    ref.read(pickedDiagnosisImageNameProvider.notifier).state = null;
    state = const AsyncData(null);
  }

  Future<void> runDiagnosis({String? notes, String? plantRecordId}) async {
    final module = ref.read(selectedDiagnosisModuleProvider);
    final image = ref.read(pickedDiagnosisImageProvider);
    if (module == null) {
      state = AsyncError(StateError('Pilih modul tanaman terlebih dahulu.'), StackTrace.current);
      return;
    }
    if (image == null) {
      state = AsyncError(StateError('Pilih foto daun/gejala terlebih dahulu.'), StackTrace.current);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final service = ref.read(diagnosisServiceProvider);
      final result = await service.diagnose(DiagnosisRequest(
        module: module,
        imageBytes: image,
        notes: notes,
        plantRecordId: plantRecordId,
      ));
      ref.invalidate(diagnosisHistoryProvider);
      ref.invalidate(latestDiagnosisProvider);
      return result;
    });
  }
}

final diagnosisControllerProvider = AsyncNotifierProvider<DiagnosisController, DiagnosisOutcome?>(DiagnosisController.new);

final diagnosisHistoryProvider = FutureProvider((ref) async {
  return ref.watch(diagnosisRepositoryProvider).list();
});

final latestDiagnosisProvider = FutureProvider((ref) async {
  return ref.watch(diagnosisRepositoryProvider).latest();
});
