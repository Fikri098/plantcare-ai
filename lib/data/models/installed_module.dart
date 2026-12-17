import '../models/common.dart';
import '../models/enums.dart';

/// A module registered as installed on this device.
class InstalledModule {
  const InstalledModule({
    required this.moduleId,
    required this.moduleName,
    required this.plantId,
    required this.plantName,
    required this.version,
    required this.schemaVersion,
    required this.minimumAppVersion,
    required this.publisherName,
    required this.publisherId,
    required this.licenseName,
    required this.isMock,
    required this.enabled,
    required this.installPath,
    required this.manifestJson,
    required this.installedAt,
    required this.updatedAt,
    required this.status,
    required this.sizeBytes,
    required this.classCount,
    required this.signatureVerified,
    required this.referenceJson,
  });

  final String moduleId;
  final String moduleName;
  final String plantId;
  final String plantName;
  final String version;
  final int schemaVersion;
  final String minimumAppVersion;
  final String publisherName;
  final String publisherId;
  final String licenseName;
  final bool isMock;
  final bool enabled;
  final String installPath;
  final String manifestJson;
  final DateTime installedAt;
  final DateTime updatedAt;
  final ModuleStatus status;
  final int sizeBytes;
  final int classCount;
  final bool signatureVerified;
  final String? referenceJson;

  Map<String, Object?> toMap() => {
        'module_id': moduleId,
        'module_name': moduleName,
        'plant_id': plantId,
        'plant_name': plantName,
        'version': version,
        'schema_version': schemaVersion,
        'minimum_app_version': minimumAppVersion,
        'publisher_name': publisherName,
        'publisher_id': publisherId,
        'license_name': licenseName,
        'is_mock': isMock ? 1 : 0,
        'enabled': enabled ? 1 : 0,
        'install_path': installPath,
        'manifest_json': manifestJson,
        'installed_at': dateToDb(installedAt),
        'updated_at': dateToDb(updatedAt),
        'status': status.name,
        'size_bytes': sizeBytes,
        'class_count': classCount,
        'signature_verified': signatureVerified ? 1 : 0,
        'reference_json': referenceJson,
      };

  factory InstalledModule.fromMap(Map<String, Object?> map) {
    return InstalledModule(
      moduleId: map['module_id'] as String,
      moduleName: map['module_name'] as String,
      plantId: map['plant_id'] as String,
      plantName: map['plant_name'] as String,
      version: map['version'] as String,
      schemaVersion: map['schema_version'] as int,
      minimumAppVersion: map['minimum_app_version'] as String,
      publisherName: map['publisher_name'] as String? ?? '',
      publisherId: map['publisher_id'] as String? ?? '',
      licenseName: map['license_name'] as String? ?? '',
      isMock: (map['is_mock'] as int? ?? 0) == 1,
      enabled: (map['enabled'] as int? ?? 1) == 1,
      installPath: map['install_path'] as String,
      manifestJson: map['manifest_json'] as String,
      installedAt: parseDate(map['installed_at']),
      updatedAt: parseDate(map['updated_at']),
      status: ModuleStatus.fromName(map['status'] as String?),
      sizeBytes: map['size_bytes'] as int? ?? 0,
      classCount: map['class_count'] as int? ?? 0,
      signatureVerified: (map['signature_verified'] as int? ?? 0) == 1,
      referenceJson: map['reference_json'] as String?,
    );
  }
}
