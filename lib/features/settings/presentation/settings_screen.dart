import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../core/widgets/section_header.dart';
import '../data/settings_providers.dart';
import '../../../app/di/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _catalogUrl;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsControllerProvider);
    _catalogUrl = TextEditingController(text: settings.catalogUrl);
  }

  @override
  void dispose() {
    _catalogUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          const SectionHeader(title: 'Tampilan'),
          AppCard(
            child: Column(
              children: [
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (values) =>
                      ref.read(settingsControllerProvider.notifier).setThemeMode(values.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Katalog modul'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('URL katalog (HTTPS). Kosongkan jika belum ada backend katalog.'),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _catalogUrl,
                  decoration: const InputDecoration(labelText: 'https://contoh.com/catalog.json'),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  onPressed: () async {
                    await ref.read(settingsControllerProvider.notifier).setCatalogUrl(_catalogUrl.text.trim());
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('URL katalog disimpan.')));
                    }
                  },
                  child: const Text('Simpan URL katalog'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Privasi & data'),
          const InfoBanner.info(
            message:
                'PlantCare AI menyimpan data secara lokal di perangkat (SQLite + file lokal). Diagnosis tidak membutuhkan backend. Katalog modul hanya diakses saat Anda memuat katalog dari URL yang dikonfigurasi.',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Versi aplikasi: ${AppConstants.appVersion}+${AppConstants.buildNumber}'),
                const SizedBox(height: AppSpacing.xs),
                const Text('Mode AI produksi: belum terintegrasi (hanya kontrak + engine MOCK untuk modul contoh).'),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () async {
                    await ref.read(catalogRepositoryProvider).clearCache();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cache katalog dihapus.')));
                    }
                  },
                  child: const Text('Hapus cache katalog'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
