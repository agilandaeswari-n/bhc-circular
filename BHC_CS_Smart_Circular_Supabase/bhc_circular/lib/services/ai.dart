import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/secrets.dart';
import '../models.dart';

class AiService {
  static Future<String> _ask(String prompt) async {
    final r = await http.post(
      Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/${Secrets.geminiModel}:generateContent'),
      headers: {'Content-Type': 'application/json', 'x-goog-api-key': Secrets.geminiApiKey},
      body: jsonEncode({'contents': [{'parts': [{'text': prompt}]}]}),
    ).timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) throw Exception('AI request failed (${r.statusCode}). Check the key and model in secrets.dart.');
    final parts = jsonDecode(utf8.decode(r.bodyBytes))['candidates'][0]['content']['parts'] as List;
    return parts.map((p) => p['text'] ?? '').join().trim();
  }

  static Future<String> gist(String text) => _ask(
      'Summarise this college circular in at most 2 short sentences, in its own language. Keep dates and deadlines. Return only the summary.\n\n$text');
  static Future<String> summary(String text) => _ask('Summarise this college circular as short key points. Plain text.\n\n$text');
  static Future<String> translate(String text, String lang) => _ask(
      'Translate into ${lang == 'ta' ? 'Tamil' : 'English'}. Return only the translation.\n\n$text');

  static Future<Map<String, String>> classify(String text) async {
    final out = await _ask('Classify this circular. Reply with JSON only: {"category": one of $categories, "priority": one of $priorities}\n\n$text');
    final m = jsonDecode(out.substring(out.indexOf('{'), out.lastIndexOf('}') + 1));
    return {
      'category': categories.contains(m['category']) ? m['category'] : 'General',
      'priority': priorities.contains(m['priority']) ? m['priority'] : 'Normal',
    };
  }

  static Future<String> briefing(List<Circular> list, String lang) => _ask(
      'Give a short spoken briefing in ${lang == 'ta' ? 'Tamil' : 'English'} for a student, urgent items first. Use only these circulars. Plain text.\n\n'
      '${list.map((c) => '- [${c.priority}] ${c.title} (${fmt(c.date)}): ${c.gist.isEmpty ? c.content : c.gist}').join('\n')}');

  static String fallbackGist(String t) => t.length <= 160 ? t : '${t.substring(0, 160)}...';
}
