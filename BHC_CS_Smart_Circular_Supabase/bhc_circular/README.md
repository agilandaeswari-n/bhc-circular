# BHC CS Smart Circular

## Setup (Supabase backend)
1. In this folder: `flutter create . --platforms=android --org in.edu.bhc` then `flutter pub get`.
2. Create a Supabase project. Run `supabase/schema.sql` in the SQL Editor.
   For demos, turn off "Confirm email" under Authentication > Providers > Email.
3. Put the project URL, publishable/anon key and Gemini key in `lib/config/secrets.dart`.
4. `flutter run`. APK: `flutter build apk`.

### Push notifications (optional)
Supabase has no push service, so delivery uses Firebase Cloud Messaging only.
1. Create a Firebase project with Android app `in.edu.bhc.bhc_circular`; put its 4 values in `secrets.dart`.
2. Download a service account JSON (Project settings > Service accounts). Never commit it.
3. With the Supabase CLI:
   `supabase link --project-ref YOUR_REF`
   `supabase secrets set FCM_SERVICE_ACCOUNT="$(cat service-account.json)"`
   `supabase functions deploy notify`

Faculty/Admin: register normally, then change `role` to `faculty` or `admin` in Table Editor > profiles.

## Module map
- Member 1, student: screens/student.dart, screens/detail.dart, screens/login.dart
- Member 2, faculty/admin: screens/staff.dart, screens/editor.dart
- Member 3, backend: services/backend.dart, models.dart, supabase/
- Member 4, AI/voice: services/ai.dart, services/voice.dart

## End-to-end test checklist
- [ ] Student register and login; faculty and admin login
- [ ] Voice input (English, Tamil), auto classify, gist, preview, edit, publish
- [ ] Push notification reaches only the target class
- [ ] Listen gist/full, play, pause, stop, replay, volume, speed
- [ ] Attachment and link open
- [ ] Acknowledge, then check statistics
- [ ] History filters and search; offline reading of cached circulars
- [ ] What I missed, daily briefing, voice command, translation

## Note
For a real release, move the Gemini key to a Cloud Function; keys inside an APK can be extracted.
