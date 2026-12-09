
enum MemberRole {
  admin,
  coordinator,
  member;

  String get label {
    switch (this) {
      case MemberRole.admin:
        return 'Administrator';
      case MemberRole.coordinator:
        return 'Coordinator';
      case MemberRole.member:
        return 'Member';
    }
  }

  static MemberRole fromValue(String value) {
    switch (value) {
      case 'admin':
        return MemberRole.admin;
      case 'coordinator':
        return MemberRole.coordinator;
      case 'member':
        return MemberRole.member;
      default:
        throw FormatException('Role tidak valid: $value');
    }
  }
}
