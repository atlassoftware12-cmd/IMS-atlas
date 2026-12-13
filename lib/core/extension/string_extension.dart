/// String helpers for normalization and safe null handling.
extension StringExtension on String? {
  bool get isNullOrBlank => this == null || this!.trim().isEmpty;

  String? get trimmedOrNull {
    if (this == null) return null;
    final trimmed = this!.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
