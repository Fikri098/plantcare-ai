/// Small, dependency-free semantic-version comparison used for module/app
/// compatibility checks. Supports `MAJOR.MINOR.PATCH` with optional
/// `-prerelease` and `+build` metadata.
class SemanticVersion implements Comparable<SemanticVersion> {
  const SemanticVersion(this.major, this.minor, this.patch, {this.preRelease = ''});

  final int major;
  final int minor;
  final int patch;
  final String preRelease;

  static final RegExp _pattern = RegExp(
    r'^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$',
  );

  factory SemanticVersion.parse(String value) {
    final trimmed = value.trim();
    final match = _pattern.firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Versi tidak valid: "$value"');
    }
    return SemanticVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      preRelease: match.group(4) ?? '',
    );
  }

  static bool isValid(String value) => _pattern.hasMatch(value.trim());

  /// Returns a negative number when [a] is older than [b].
  static int compare(String a, String b) {
    return SemanticVersion.parse(a).compareTo(SemanticVersion.parse(b));
  }

  @override
  int compareTo(SemanticVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    return _comparePreRelease(preRelease, other.preRelease);
  }

  static int _comparePreRelease(String a, String b) {
    if (a == b) return 0;
    // A version without prerelease is newer than one with prerelease.
    if (a.isEmpty) return 1;
    if (b.isEmpty) return -1;
    final left = a.split('.');
    final right = b.split('.');
    final length = left.length < right.length ? left.length : right.length;
    for (var i = 0; i < length; i++) {
      final l = left[i];
      final r = right[i];
      final lNum = int.tryParse(l);
      final rNum = int.tryParse(r);
      if (lNum != null && rNum != null) {
        if (lNum != rNum) return lNum.compareTo(rNum);
      } else if (lNum != null) {
        return -1; // numeric identifiers have lower precedence
      } else if (rNum != null) {
        return 1;
      } else {
        final cmp = l.compareTo(r);
        if (cmp != 0) return cmp;
      }
    }
    return left.length.compareTo(right.length);
  }

  @override
  bool operator ==(Object other) =>
      other is SemanticVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch, preRelease);

  @override
  String toString() =>
      preRelease.isEmpty ? '$major.$minor.$patch' : '$major.$minor.$patch-$preRelease';
}
