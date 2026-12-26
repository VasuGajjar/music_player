/// The Firebase project that keeps the accounts. It belongs to whoever builds
/// the app; see README.md.
class FirebaseProject {
  const FirebaseProject({required this.id, required this.apiKey});

  /// The project the app was built with, or null if it was built without.
  static FirebaseProject? fromEnvironment() {
    const id = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    return id.isEmpty || apiKey.isEmpty
        ? null
        : const FirebaseProject(id: id, apiKey: apiKey);
  }

  final String id;

  /// Tells Firebase which project is meant. It is no secret and gives access to
  /// nothing: that takes a user's token.
  final String apiKey;
}
