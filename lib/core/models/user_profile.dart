/// Дані профілю, які Firebase Authentication не зберігає (або дублює для
/// запитів): документ `users/{uid}`.
class UserProfile {
  const UserProfile({
    this.displayName = '',
    this.email = '',
    this.desiredPosition = '',
    this.photoUrl = '',
  });

  final String displayName;
  final String email;
  final String desiredPosition;
  final String photoUrl;
}
