import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../models.dart';
import '../services/ai.dart';
import '../services/backend.dart';
import '../services/voice.dart';

class EditorScreen extends StatefulWidget {
  final AppUser user;
  final Circular? existing;
  const EditorScreen(this.user, this.existing, {super.key});
  @override
  State<EditorScreen> createState() => _EditorState();
}

class _EditorState extends State<EditorScreen> {
  late final Circular c = widget.existing ?? Circular();
  late final title = TextEditingController(text: c.title), content = TextEditingController(text: c.content),
      gist = TextEditingController(text: c.gist), link = TextEditingController(text: c.link);
  Uint8List? file;
  bool preview = false, busy = false, listening = false;

  @override
  void dispose() {
    Voice.stopListening();
    for (final t in [title, content, gist, link]) { t.dispose(); }
    super.dispose();
  }

  Future<void> mic() async {
    if (listening) {
      await Voice.stopListening();
      return setState(() => listening = false);
    }
    final before = content.text;
    final ok = await Voice.listen((t, done) {
      if (!mounted) return;
      content.text = '$before $t'.trim();
      if (done) setState(() => listening = false);
    });
    if (!mounted) return;
    if (!ok) return toast(context, 'Speech recognition is not available');
    setState(() => listening = true);
  }

  Future<void> run(Future<void> Function() job) async {
    setState(() => busy = true);
    try { await job(); } catch (e) { if (mounted) toast(context, e); }
    if (mounted) setState(() => busy = false);
  }

  Future<void> pick() async {
    final r = await FilePicker.platform.pickFiles(withData: true, type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'xls', 'xlsx']);
    final f = r?.files.single;
    if (f?.bytes == null) return;
    if (f!.size > 10 * 1024 * 1024) { if (mounted) toast(context, 'File must be under 10 MB'); return; }
    setState(() { file = f.bytes; c.attachmentName = f.name; });
  }

  Future<void> toPreview() => run(() async {
    if (title.text.trim().isEmpty || content.text.trim().isEmpty) throw 'Title and content are required';
    c..title = title.text.trim()..content = content.text.trim()..link = link.text.trim();
    if (gist.text.trim().isEmpty) {
      try { gist.text = await AiService.gist(c.content); } catch (e) {
        gist.text = AiService.fallbackGist(c.content);
        if (mounted) toast(context, e);
      }
    }
    c.gist = gist.text.trim();
    preview = true;
  });

  Future<void> publish() => run(() async {
    if (file != null) {
      c.attachmentUrl = await Backend.upload(c.attachmentName, file!);
      file = null;
    }
    final pushed = await Backend.save(c);
    if (mounted) { toast(context, pushed ? 'Published' : 'Published, but the push notification failed'); Navigator.pop(context); }
  });

  Widget drop(String label, String value, List<String> items, void Function(String) set) => DropdownButtonFormField<String>(
    initialValue: value, key: ValueKey('$label$value'), decoration: InputDecoration(labelText: label),
    items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))], onChanged: (v) => setState(() => set(v!)));

  Widget dateTile(String label, DateTime value, void Function(DateTime) set) => ListTile(
    title: Text('$label: ${fmt(value)}'), trailing: const Icon(Icons.calendar_today),
    onTap: () async {
      final d = await showDatePicker(context: context, initialDate: value, firstDate: DateTime(2020), lastDate: DateTime(2035));
      if (d != null) setState(() => set(d));
    });

  List<Widget> form() => [
    TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
    SegmentedButton<String>(
      segments: const [ButtonSegment(value: 'en', label: Text('English voice')), ButtonSegment(value: 'ta', label: Text('தமிழ்'))],
      selected: {Voice.lang}, onSelectionChanged: (v) => setState(() => Voice.lang = v.first)),
    FilledButton.tonalIcon(onPressed: mic, icon: Icon(listening ? Icons.stop : Icons.mic), label: Text(listening ? 'Stop' : 'Speak the circular')),
    TextField(controller: content, maxLines: 6, decoration: const InputDecoration(labelText: 'Content')),
    TextField(controller: gist, maxLines: 2, decoration: const InputDecoration(labelText: 'Gist (leave empty to generate)')),
    OutlinedButton(onPressed: () => run(() async {
      final r = await AiService.classify('${title.text}\n${content.text}');
      c..category = r['category']!..priority = r['priority']!;
    }), child: const Text('Auto classify')),
    drop('Category', c.category, categories, (v) => c.category = v),
    drop('Priority', c.priority, priorities, (v) => c.priority = v),
    drop('Department', c.department, departments, (v) => c.department = v),
    drop('Target class', c.targetClass, classes, (v) => c.targetClass = v),
    dateTile('Date', c.date, (d) => c.date = d),
    dateTile('Expiry', c.expiryDate, (d) => c.expiryDate = d),
    TextField(controller: link, decoration: const InputDecoration(labelText: 'Form or web link (optional)')),
    OutlinedButton.icon(onPressed: pick, icon: const Icon(Icons.attach_file),
        label: Text(c.attachmentName.isEmpty ? 'Add attachment' : c.attachmentName)),
    SwitchListTile(title: const Text('Acknowledgement required'), value: c.ackRequired, onChanged: (v) => setState(() => c.ackRequired = v)),
    FilledButton(onPressed: busy || listening ? null : toPreview, child: const Text('Preview')),
  ];

  List<Widget> review() => [
    Text(c.title, style: Theme.of(context).textTheme.headlineSmall),
    Text('${fmt(c.date)} | ${c.department} | ${c.targetClass} | ${c.priority} | ${c.category}'),
    const Divider(),
    Text(c.content),
    Card(child: ListTile(title: const Text('Gist'), subtitle: Text(c.gist),
        trailing: IconButton(icon: const Icon(Icons.volume_up), onPressed: () => Voice.speak(c.gist)))),
    if (c.attachmentName.isNotEmpty) Text('Attachment: ${c.attachmentName}'),
    if (c.link.isNotEmpty) Text('Link: ${c.link}'),
    Text(c.ackRequired ? 'Acknowledgement required' : 'No acknowledgement needed'),
    OutlinedButton(onPressed: () => setState(() => preview = false), child: const Text('Edit')),
    FilledButton(onPressed: busy ? null : publish, child: const Text('Publish')),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(preview ? 'Preview' : widget.existing == null ? 'Create circular' : 'Edit circular')),
    body: widget.user.isStaff
        ? SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [if (busy) const LinearProgressIndicator(), ...preview ? review() : form()]))
        : const Center(child: Text('Only Faculty or Admin can publish.')),
  );
}
