/// Поточний користувач застосунку (не залежить від типів Firebase).
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;

  /// Ім’я для відображення; якщо його немає — частина пошти до «@».
  String get name {
    final value = displayName?.trim() ?? '';
    if (value.isNotEmpty) return value;
    final local = email.split('@').first;
    return local.isEmpty ? 'користувач' : local;
  }

  AppUser copyWith({String? displayName, String? photoUrl, bool clearPhoto = false}) {
    return AppUser(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
    );
  }
}
