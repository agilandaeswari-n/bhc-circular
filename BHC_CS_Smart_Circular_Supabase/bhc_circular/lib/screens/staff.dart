import 'package:flutter/material.dart';
import '../models.dart';
import '../services/backend.dart';
import 'editor.dart';
import 'student.dart';

class StaffHome extends StatefulWidget {
  final AppUser user;
  const StaffHome(this.user, {super.key});
  @override
  State<StaffHome> createState() => _StaffState();
}

class _StaffState extends State<StaffHome> {
  late final stream = Backend.circulars();
  void edit([Circular? c]) => Navigator.push(context, MaterialPageRoute(builder: (_) => EditorScreen(widget.user, c)));

  Future<void> stats(Circular c) => showModalBottomSheet(context: context, builder: (sheet) => FutureBuilder(
    future: Backend.stats(c),
    builder: (_, s) => Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(c.title, style: Theme.of(context).textTheme.titleMedium),
      if (s.hasError) Text('${s.error}') else if (!s.hasData) const CircularProgressIndicator()
      else for (final e in s.data!.entries) ListTile(title: Text(e.key), trailing: Text('${e.value}')),
      OverflowBar(children: [
        TextButton(onPressed: () { Navigator.pop(sheet); edit(c); }, child: const Text('Edit')),
        TextButton(onPressed: () { Navigator.pop(sheet); Backend.delete(c.id); }, child: const Text('Delete')),
      ]),
    ]))));

  @override
  Widget build(BuildContext context) {
    final admin = widget.user.role == 'admin';
    return Scaffold(
      appBar: AppBar(title: Text(admin ? 'Admin dashboard' : 'Faculty dashboard'), actions: [
        IconButton(tooltip: 'Log out', icon: const Icon(Icons.logout), onPressed: Backend.logout),
      ]),
      body: StreamBuilder(stream: stream, builder: (_, s) {
        if (s.hasError) return Center(child: Text('${s.error}'));
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final list = s.data!.where((c) => admin || c.createdBy == widget.user.uid).toList();
        return ListView(children: [
          ListTile(title: Text('${list.length} circulars | ${list.where((c) => !c.expired).length} active | ${list.where((c) => c.priority == 'Urgent').length} urgent'),
              subtitle: const Text('Tap a circular for statistics, edit or delete')),
          for (final c in list) CircularCard(c, onTap: () => stats(c)),
        ]);
      }),
      floatingActionButton: FloatingActionButton.extended(onPressed: edit, icon: const Icon(Icons.add), label: const Text('Create circular')),
    );
  }
}
