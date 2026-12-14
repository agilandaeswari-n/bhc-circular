// PUT YOUR KEYS HERE. Do not push this file with real keys to GitHub.
class Secrets {
  // Supabase dashboard > Project Settings > API Keys
  static const supabaseUrl = 'https://YOUR_PROJECT_REF.supabase.co';
  static const supabaseKey = 'YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY';
  // Only for push notification delivery (Firebase Cloud Messaging).
  // Leave unchanged to run without push.
  static const firebaseApiKey = 'YOUR_FIREBASE_API_KEY';
  static const firebaseAppId = 'YOUR_FIREBASE_APP_ID';
  static const firebaseSenderId = 'YOUR_MESSAGING_SENDER_ID';
  static const firebaseProjectId = 'YOUR_FIREBASE_PROJECT_ID';
  // Google AI Studio key (AI gist, translation, classification)
  static const geminiApiKey = 'YOUR_GEMINI_API_KEY';
  static const geminiModel = 'gemini-flash-latest';
}
