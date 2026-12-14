const categories = ['General', 'Department', 'Class', 'Examination', 'Placement', 'Events'];
const priorities = ['Normal', 'Important', 'Urgent'];
const departments = ['CS', 'ALL'];
const classes = ['ALL', 'I BSc CS', 'II BSc CS', 'III BSc CS', 'I MSc CS', 'II MSc CS'];

String topicOf(String prefix, String v) => '${prefix}_${v.replaceAll(RegExp(r'[^A-Za-z0-9]'), '_')}';
String fmt(DateTime d) => '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

class AppUser {
  final String uid, name, email, role, className, department;
  AppUser(this.uid, Map<String, dynamic> m)
      : name = m['name'] ?? '', email = m['email'] ?? '', role = m['role'] ?? 'student',
        className = m['class_name'] ?? 'ALL', department = m['department'] ?? 'CS';
  bool get isStaff => role == 'faculty' || role == 'admin';
}

class Circular {
  String id, title, content, gist, department, targetClass, priority, category, attachmentUrl, attachmentName, link, createdBy;
  DateTime date, expiryDate;
  bool ackRequired;
  Circular({this.id = '', this.title = '', this.content = '', this.gist = '', this.department = 'CS',
    this.targetClass = 'ALL', this.priority = 'Normal', this.category = 'General', this.attachmentUrl = '',
    this.attachmentName = '', this.link = '', this.createdBy = '', DateTime? date, DateTime? expiryDate,
    this.ackRequired = false})
      : date = date ?? DateTime.now(), expiryDate = expiryDate ?? DateTime.now().add(const Duration(days: 30));

  factory Circular.fromMap(Map<String, dynamic> m) {
    DateTime t(String k) => DateTime.tryParse('${m[k]}')?.toLocal() ?? DateTime.now();
    String s(String k, [String v = '']) => m[k] ?? v;
    return Circular(id: '${m['id']}', title: s('title'), content: s('content'), gist: s('gist'),
      department: s('department', 'CS'), targetClass: s('target_class', 'ALL'), priority: s('priority', 'Normal'),
      category: s('category', 'General'), attachmentUrl: s('attachment_path'), attachmentName: s('attachment_name'),
      link: s('link'), createdBy: s('created_by'), date: t('date'), expiryDate: t('expiry_date'),
      ackRequired: m['ack_required'] ?? false);
  }
  Map<String, dynamic> toMap() => {'title': title, 'content': content, 'gist': gist, 'department': department,
    'target_class': targetClass, 'priority': priority, 'category': category, 'attachment_path': attachmentUrl,
    'attachment_name': attachmentName, 'link': link, 'date': date.toUtc().toIso8601String(),
    'expiry_date': expiryDate.toUtc().toIso8601String(), 'ack_required': ackRequired};

  bool get expired => expiryDate.add(const Duration(days: 1)).isBefore(DateTime.now());
  bool visibleTo(AppUser u) => (targetClass == 'ALL' || targetClass == u.className) &&
      (department == 'ALL' || department == u.department);
}
