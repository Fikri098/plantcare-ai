import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/logging/app_logger.dart';
import '../../core/storage/local_storage.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/database_factory_config.dart';
import '../di/providers.dart';

Future<ProviderContainer> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDatabaseFactory();
  await Formatters.ensureLocalized();
  final storage = await LocalStorage.create();
  AppLogger.info('Storage root: ${storage.root.path}');
  return ProviderContainer(
    overrides: [
      localStorageProvider.overrideWithValue(storage),
    ],
  );
}
