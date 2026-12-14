import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart';
import '../models.dart';
import '../services/ai.dart';
import '../services/backend.dart';
import '../services/voice.dart';

class DetailScreen extends StatefulWidget {
  final Circular c;
  const DetailScreen(this.c, {super.key});
  @override
  State<DetailScreen> createState() => _DetailState();
}

class _DetailState extends State<DetailScreen> {
  String? extra;
  bool acked = false, busy = false;
  Circular get c => widget.c;

  @override
  void initState() {
    super.initState();
    Backend.track(c.id, 'opened').catchError((_) {});
    Backend.myStatus().first.then((m) {
      if (mounted) setState(() => acked = m[c.id]?['acknowledged'] == true);
    });
  }

  @override
  void dispose() { Voice.stop(); super.dispose(); }

  Future<void> listen(String text) async {
    setState(() => busy = true);
    var t = text;
    if (Voice.lang == 'ta') {
      try { t = await AiService.translate(text, 'ta'); } catch (e) { if (mounted) toast(context, e); }
    }
    await Voice.speak(t);
    Backend.track(c.id, 'listened').catchError((_) {});
    if (mounted) setState(() => busy = false);
  }

  Future<void> ai(Future<String> Function() job) async {
    setState(() => busy = true);
    try { extra = await job(); } catch (e) { if (mounted) toast(context, e); }
    if (mounted) setState(() => busy = false);
  }

  Future<void> openUrl(String u) async {
    final ok = await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!ok && mounted) toast(context, 'Could not open the link');
  }

  Widget btn(IconData i, String tip, VoidCallback f) => IconButton(icon: Icon(i), tooltip: tip, onPressed: f);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Circular')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(c.title, style: Theme.of(context).textTheme.headlineSmall),
      Text('${fmt(c.date)} | ${c.department} | ${c.targetClass} | ${c.priority} | ${c.category}\nValid until ${fmt(c.expiryDate)}'),
      const Divider(),
      Text(c.content),
      if (busy) const LinearProgressIndicator(),
      const SizedBox(height: 16),
      Wrap(spacing: 8, children: [
        FilledButton.icon(onPressed: () => listen(c.gist.isEmpty ? c.content : c.gist), icon: const Icon(Icons.volume_up), label: const Text('Listen gist')),
        FilledButton.tonal(onPressed: () => listen('${c.title}. ${c.content}'), child: const Text('Listen full')),
        OutlinedButton(onPressed: () => ai(() => AiService.summary(c.content)), child: const Text('AI summary')),
        OutlinedButton(onPressed: () => ai(() => AiService.translate(c.content, 'ta')), child: const Text('தமிழ்')),
        OutlinedButton(onPressed: () => ai(() => AiService.translate(c.content, 'en')), child: const Text('English')),
      ]),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        btn(Icons.play_arrow, 'Play', Voice.resume),
        btn(Icons.pause, 'Pause', Voice.pause),
        btn(Icons.stop, 'Stop', Voice.stop),
        btn(Icons.replay, 'Replay', Voice.replay),
      ]),
      const Text('Volume'),
      Slider(value: Voice.volume, onChanged: (v) => setState(() => Voice.volume = v)),
      const Text('Speed'),
      Slider(value: Voice.speed, min: 0.2, max: 1, onChanged: (v) => setState(() => Voice.speed = v)),
      if (extra != null) Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(extra!))),
      if (c.attachmentUrl.isNotEmpty) Card(child: ListTile(leading: const Icon(Icons.attach_file),
          title: Text(c.attachmentName), trailing: const Icon(Icons.download), onTap: () async {
            try { await openUrl(await Backend.signedUrl(c.attachmentUrl)); }
            catch (e) { if (context.mounted) toast(context, e); }
          })),
      if (c.link.isNotEmpty) Card(child: ListTile(leading: const Icon(Icons.link), title: Text(c.link), onTap: () => openUrl(c.link))),
      if (c.ackRequired) FilledButton(
        onPressed: acked ? null : () async {
          try {
            await Backend.track(c.id, 'acknowledged');
            if (mounted) setState(() => acked = true);
          } catch (e) { if (context.mounted) toast(context, e); }
        },
        child: Text(acked ? 'Acknowledged' : 'Acknowledge')),
    ]),
  );
}
