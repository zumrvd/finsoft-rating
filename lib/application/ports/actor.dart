/// Authenticated or local operator identity passed to application use cases
/// and repository mutations for audit logging.
final class Actor {
  /// Creates an [Actor].
  const Actor({required this.id, required this.role});

  /// Stable actor identifier (never a display name or PII).
  final String id;

  /// Role identifier (e.g., `operator`, `admin`).
  final String role;
}
