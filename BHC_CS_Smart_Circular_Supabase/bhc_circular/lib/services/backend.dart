import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models.dart';

typedef Row = Map<String, dynamic>;

class Backend {
  static SupabaseClient get db => Supabase.instance.client;
  static GoTrueClient get auth => db.auth;
  static String get uid => auth.currentUser!.id;
  static bool pushReady = false;

  static Future<void> login(String email, String pass) => auth.signInWithPassword(email: email, password: pass);

  // The database trigger creates the profile and always sets the role to student.
  static Future<void> register(String name, String email, String pass, String cls) async {
    final r = await auth.signUp(email: email, password: pass, data: {'name': name, 'class_name': cls});
    if (r.session == null) throw 'Check your email to confirm the account, then log in.';
  }

  /// Offline cache: shows saved rows first, then live rows, and retries if the connection drops.
  static Stream<List<Row>> _cached(String key, Stream<List<Row>> Function() live) async* {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(key);
    var have = saved != null;
    if (saved != null) yield List<Row>.from(jsonDecode(saved));
    while (auth.currentUser != null) {
      try {
        await for (final rows in live()) {
          have = true;
          await prefs.setString(key, jsonEncode(rows));
          yield rows;
        }
      } catch (_) {
        if (!have) rethrow;
      }
      await Future.delayed(const Duration(seconds: 5));
    }
  }

  static Stream<AppUser?> user(String id) => _cached('profile_$id',
          () => db.from('profiles').stream(primaryKey: ['id']).eq('id', id))
      .map((r) => r.isEmpty ? null : AppUser(id, r.first));

  static Future<void> registerDevice() async {
    if (!pushReady) return;
    final m = FirebaseMessaging.instance;
    await m.requestPermission();
    Future<void> save(String t) => db.rpc('register_token', params: {'p_token': t});
    final token = await m.getToken();
    if (token != null) await save(token);
    m.onTokenRefresh.listen((t) { if (auth.currentUser != null) save(t); });
  }

  static Future<void> logout() async {
    if (pushReady) {
      try {
        final t = await FirebaseMessaging.instance.getToken();
        if (t != null) await db.from('device_tokens').delete().eq('token', t);
      } catch (_) {}
    }
    await auth.signOut();
  }

  static Stream<List<Circular>> circulars() => _cached('circulars_$uid',
          () => db.from('circulars').stream(primaryKey: ['id']).order('date', ascending: false))
      .map((r) => r.map(Circular.fromMap).toList());

  /// Returns false if the circular was saved but the push notification failed.
  static Future<bool> save(Circular c) async {
    if (c.id.isNotEmpty) {
      await db.from('circulars').update(c.toMap()).eq('id', c.id);
      return true;
    }
    final row = await db.from('circulars').insert({...c.toMap(), 'created_by': uid}).select('id').single();
    try {
      await db.functions.invoke('notify', body: {'id': row['id']});
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> delete(String id) => db.from('circulars').delete().eq('id', id);

  static Future<String> upload(String name, Uint8List bytes) async {
    final path = '${DateTime.now().millisecondsSinceEpoch}_${name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
    await db.storage.from('attachments').uploadBinary(path, bytes);
    return path;
  }

  static Future<String> signedUrl(String path) => db.storage.from('attachments').createSignedUrl(path, 3600);

  /// status: opened | listened | acknowledged. These rows are also the analytics data.
  static Future<void> track(String circularId, String status) => db.from('acknowledgements').upsert({
    'circular_id': circularId, 'student_id': uid, status: true,
    if (status == 'acknowledged') 'acknowledged_at': DateTime.now().toUtc().toIso8601String(),
  }, onConflict: 'circular_id,student_id');

  static Stream<Map<String, Row>> myStatus() => _cached('status_$uid',
          () => db.from('acknowledgements').stream(primaryKey: ['circular_id', 'student_id']).eq('student_id', uid))
      .map((r) => {for (final d in r) d['circular_id'] as String: d});

  static Future<Map<String, int>> stats(Circular c) async {
    final acks = await db.from('acknowledgements').select().eq('circular_id', c.id);
    final students = await db.from('profiles').select().eq('role', 'student');
    int n(String k) => acks.where((d) => d[k] == true).length;
    return {
      'Targeted': students.where((d) => c.visibleTo(AppUser(d['id'], d))).length,
      'Opened': n('opened'), 'Listened': n('listened'), 'Acknowledged': n('acknowledged'),
    };
  }
}
