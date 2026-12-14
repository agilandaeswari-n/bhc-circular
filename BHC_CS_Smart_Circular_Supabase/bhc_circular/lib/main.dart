import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/secrets.dart';
import 'models.dart';
import 'services/backend.dart';
import 'screens/login.dart';
import 'screens/student.dart';
import 'screens/staff.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: Secrets.supabaseUrl, anonKey: Secrets.supabaseKey);
  if (!Secrets.firebaseApiKey.startsWith('YOUR_')) {
    try {
      await Firebase.initializeApp(options: const FirebaseOptions(
        apiKey: Secrets.firebaseApiKey, appId: Secrets.firebaseAppId,
        messagingSenderId: Secrets.firebaseSenderId, projectId: Secrets.firebaseProjectId));
      Backend.pushReady = true;
    } catch (e) {
      debugPrint('Push disabled: $e');
    }
  }
  runApp(MaterialApp(
    title: 'BHC CS Smart Circular',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF12355B)),
    home: const AuthGate(),
  ));
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: Backend.auth.onAuthStateChange,
    builder: (_, _) {
      final user = Backend.auth.currentUser;
      return user == null ? const LoginScreen() : ProfileGate(user.id, key: ValueKey(user.id));
    });
}

class ProfileGate extends StatefulWidget {
  final String uid;
  const ProfileGate(this.uid, {super.key});
  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late final stream = Backend.user(widget.uid);
  @override
  Widget build(BuildContext context) => StreamBuilder<AppUser?>(
    stream: stream,
    builder: (_, u) {
      if (u.data != null) return u.data!.isStaff ? StaffHome(u.data!) : StudentHome(u.data!);
      return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(u.hasError ? 'Could not load profile: ${u.error}' : 'Loading profile...', textAlign: TextAlign.center),
        TextButton(onPressed: Backend.logout, child: const Text('Log out')),
      ])));
    });
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}

void toast(BuildContext c, Object m) {
  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text('$m')));
}
