import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../models.dart';
import '../services/ai.dart';
import '../services/backend.dart';
import '../services/voice.dart';
import 'detail.dart';

class CircularCard extends StatelessWidget {
  final Circular c;
  final bool unread;
  final VoidCallback onTap;
  const CircularCard(this.c, {super.key, this.unread = false, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
    color: c.priority == 'Urgent' ? Theme.of(context).colorScheme.errorContainer : null,
    child: ListTile(
      onTap: onTap,
      leading: Icon(c.priority == 'Urgent' ? Icons.warning : c.priority == 'Important' ? Icons.priority_high : Icons.article),
      title: Text(c.title, style: TextStyle(fontWeight: unread ? FontWeight.bold : null)),
      subtitle: Text('${fmt(c.date)} | ${c.department} | ${c.targetClass} | ${c.priority}${unread ? ' | NEW' : ''}'),
    ),
  );
}

class StudentHome extends StatefulWidget {
  final AppUser user;
  const StudentHome(this.user, {super.key});
  @override
  State<StudentHome> createState() => _StudentState();
}

class _StudentState extends State<StudentHome> {
  int tab = 0;
  String time = 'All', category = 'All';
  final search = TextEditingController();
  late final stream = Backend.circulars();
  late final status = Backend.myStatus();
  List<Circular> mine = [];
  Set<String> opened = {};

  @override
  void initState() {
    super.initState();
    Backend.registerDevice().catchError((_) {});
    if (Backend.pushReady) FirebaseMessaging.onMessage.listen((m) {
      if (mounted) toast(context, m.notification?.title ?? 'New circular');
    });
  }

  bool match(Circular c) {
    final now = DateTime.now(), today = DateTime(now.year, now.month, now.day);
    final from = switch (time) {
      'Today' => today,
      'This Week' => today.subtract(Duration(days: now.weekday - 1)),
      'This Month' => DateTime(now.year, now.month),
      _ => DateTime(2000),
    };
    final q = search.text.toLowerCase();
    return !c.date.isBefore(from) && (category == 'All' || c.category == category) &&
        (q.isEmpty || '${c.title} ${c.content} ${c.gist} ${c.category}'.toLowerCase().contains(q));
  }

  void open(Circular c) => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(c)));

  Future<void> brief(bool missedOnly) async {
    final list = mine.where((c) => !c.expired && (missedOnly
        ? !opened.contains(c.id)
        : DateTime.now().difference(c.date).inDays < 2 || c.priority == 'Urgent')).take(15).toList();
    if (list.isEmpty) return toast(context, missedOnly ? 'You have not missed anything.' : 'No new circulars today.');
    String text;
    try {
      text = await AiService.briefing(list, Voice.lang);
    } catch (_) {
      text = list.map((c) => '${c.title}. ${c.gist}').join('\n');
    }
    if (!mounted) return;
    Voice.speak(text);
    await showDialog(context: context, builder: (_) => AlertDialog(
      title: Text(missedOnly ? 'What you missed' : 'Daily briefing'),
      content: SingleChildScrollView(child: Text(text))));
    Voice.stop();
  }

  Future<void> command() async {
    toast(context, 'Say: missed, briefing, history, or search followed by a word');
    final ok = await Voice.listen((t, done) {
      if (!done || !mounted) return;
      final s = t.toLowerCase();
      if (s.contains('miss')) {
        brief(true);
      } else if (s.contains('brief')) {
        brief(false);
      } else if (s.contains('history')) {
        setState(() => tab = 1);
      } else {
        setState(() { tab = 1; search.text = s.replaceFirst('search', '').trim(); });
      }
    });
    if (!ok && mounted) toast(context, 'Microphone is not available');
  }

  Widget chips(List<String> values, String selected, void Function(String) pick) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(children: [for (final v in values) Padding(padding: const EdgeInsets.all(4),
      child: ChoiceChip(label: Text(v), selected: v == selected, onSelected: (_) => setState(() => pick(v))))]));

  Widget profile() => ListView(padding: const EdgeInsets.all(16), children: [
    ListTile(title: Text(widget.user.name), subtitle: Text('${widget.user.email}\n${widget.user.className} | ${widget.user.department}')),
    const Text('Voice language'),
    SegmentedButton<String>(
      segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'ta', label: Text('தமிழ்'))],
      selected: {Voice.lang}, onSelectionChanged: (v) => setState(() => Voice.lang = v.first)),
    const Text('Speech speed'),
    Slider(value: Voice.speed, min: 0.2, max: 1, onChanged: (v) => setState(() => Voice.speed = v)),
    const Text('Volume'),
    Slider(value: Voice.volume, onChanged: (v) => setState(() => Voice.volume = v)),
    OutlinedButton(onPressed: Backend.logout, child: const Text('Log out')),
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(['New circulars', 'History and search', 'Profile'][tab]), actions: [
      IconButton(tooltip: 'Tell me what I missed', icon: const Icon(Icons.notifications_active), onPressed: () => brief(true)),
      IconButton(tooltip: 'Daily briefing', icon: const Icon(Icons.today), onPressed: () => brief(false)),
      IconButton(tooltip: 'Voice command', icon: const Icon(Icons.mic), onPressed: command),
    ]),
    body: IndexedStack(index: tab == 2 ? 1 : 0, children: [StreamBuilder(stream: status, builder: (_, s) => StreamBuilder(stream: stream, builder: (_, snap) {
      if (snap.hasError || s.hasError) return Center(child: Text('Could not load: ${snap.error ?? s.error}'));
      if (!snap.hasData || !s.hasData) return const Center(child: CircularProgressIndicator());
      mine = snap.data!.where((c) => c.visibleTo(widget.user)).toList();
      opened = s.data!.entries.where((e) => e.value['opened'] == true).map((e) => e.key).toSet();
      final list = tab == 0 ? mine.where((c) => !c.expired).toList() : mine.where(match).toList();
      if (tab == 0) list.sort((a, b) => priorities.indexOf(b.priority) - priorities.indexOf(a.priority));
      return Column(children: [
        if (tab == 1) ...[
          TextField(controller: search, onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'CIA, Placement, Exam, Holiday...')),
          chips(['All', 'Today', 'This Week', 'This Month'], time, (v) => time = v),
          chips(['All', ...categories], category, (v) => category = v),
        ],
        Expanded(child: list.isEmpty
            ? const Center(child: Text('No circulars here yet.'))
            : ListView(children: [for (final c in list) CircularCard(c, unread: !opened.contains(c.id), onTap: () => open(c))])),
      ]);
    })), profile()]),
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: const [
      NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.history), label: 'History'),
      NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
    ]),
  );
}
