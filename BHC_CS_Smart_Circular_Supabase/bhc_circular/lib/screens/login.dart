import 'package:flutter/material.dart';
import '../main.dart';
import '../models.dart';
import '../services/backend.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final name = TextEditingController(), email = TextEditingController(), pass = TextEditingController();
  bool signup = false, busy = false;
  String cls = classes[1];

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      signup
          ? await Backend.register(name.text.trim(), email.text.trim(), pass.text, cls)
          : await Backend.login(email.text.trim(), pass.text);
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.campaign, size: 64),
      Text('BHC CS Smart Circular', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      const Text('Student, Faculty and Admin login', textAlign: TextAlign.center),
      if (signup) TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
      TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
      if (signup) DropdownButtonFormField<String>(
        initialValue: cls,
        items: [for (final c in classes.skip(1)) DropdownMenuItem(value: c, child: Text(c))],
        onChanged: (v) => cls = v!),
      const SizedBox(height: 16),
      FilledButton(onPressed: busy ? null : submit, child: Text(signup ? 'Create student account' : 'Log in')),
      TextButton(onPressed: () => setState(() => signup = !signup),
          child: Text(signup ? 'I already have an account' : 'New student? Register')),
    ])),
  );
}
