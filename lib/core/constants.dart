class AppConstants {
  AppConstants._();

  // Firestore collections & subcollections
  static const String usersCollection = 'users';
  static const String friendsSubcollection = 'amis';
  static const String requestsCollection = 'demandes';
  static const String postsCollection = 'posts';
  static const String likesSubcollection = 'jaime';
  static const String commentsSubcollection = 'commentaires';

  // Storage paths
  static const String usersStorageRoot = 'utilisateurs';

  // Supabase Storage configuration
  static const String supabaseUrl = 'https://qispbxsphqumpbvjlsyr.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_qGHhY2elNk3cTN1-gf20Vg_ZIxAog7v';
  static const String supabasePostImagesBucket = 'post-images';

  // Post, profile, and feed limits
  static const int maxPostPhotos = 4;
  static const int maxPostTextLength = 500;
  static const int maxBioLength = 160;
  static const int minNameLength = 2;
  static const int maxNameLength = 60;
  static const int minCommentLength = 1;
  static const int maxCommentLength = 300;
  static const int feedPageSize = 10;
  static const int whereInChunkSize = 30;
  static const int aiImageMaxSide = 512;
  static const int uploadImageMaxSide = 1080;
  static const int maxStorageImageBytes = 2 * 1024 * 1024;

  // Gemini model via Firebase AI Logic (verify current models & quotas officially)
  // Vérifié le 26/11/2026. Alternative plus puissante : 'gemini-3.8-flash'.
  static const String geminiModel = 'gemini-3.5-flash-lite';
  static const Duration aiTimeout = Duration(seconds: 25);
}