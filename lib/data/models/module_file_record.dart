class ModuleFileRecord {
  const ModuleFileRecord({
    required this.moduleId,
    required this.relativePath,
    required this.role,
    required this.sizeBytes,
    this.sha256,
  });

  final String moduleId;
  final String relativePath;
  final String role;
  final String? sha256;
  final int sizeBytes;

  Map<String, Object?> toMap() => {
        'module_id': moduleId,
        'relative_path': relativePath,
        'role': role,
        'sha256': sha256,
        'size_bytes': sizeBytes,
      };

  factory ModuleFileRecord.fromMap(Map<String, Object?> map) => ModuleFileRecord(
        moduleId: map['module_id'] as String,
        relativePath: map['relative_path'] as String,
        role: map['role'] as String,
        sha256: map['sha256'] as String?,
        sizeBytes: map['size_bytes'] as int? ?? 0,
      );
}
