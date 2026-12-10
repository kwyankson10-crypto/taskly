import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const TasklyApp());

const _brand = Color(0xFF4F46E5);

class TasklyApp extends StatelessWidget {
  const TasklyApp({super.key, this.skipSplash = false});
  final bool skipSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Taskly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: _brand),
        scaffoldBackgroundColor: const Color(0xFFF5F6FB),
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
          ),
        ),
      ),
      home: skipSplash ? const HomeScreen() : const SplashScreen(),
    );
  }
}

// ---------------------------------------------------------------- Splash

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, a, _) =>
            FadeTransition(opacity: a, child: const HomeScreen()),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
          ),
        ),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Opacity(
              opacity: v.clamp(0, 1),
              child: Transform.scale(scale: 0.6 + 0.4 * v, child: child),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(blurRadius: 30, color: Colors.black26),
                    ],
                  ),
                  child: const Icon(Icons.task_alt_rounded,
                      size: 56, color: _brand),
                ),
                const SizedBox(height: 22),
                const Text('Taskly',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5)),
                const SizedBox(height: 6),
                const Text('Get things done, beautifully.',
                    style: TextStyle(color: Colors.white70, fontSize: 15)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Model

enum Priority { low, medium, high }

extension PriorityX on Priority {
  String get label => const ['Low', 'Medium', 'High'][index];
  Color get color =>
      const [Color(0xFF10B981), Color(0xFFF59E0B), Color(0xFFEF4444)][index];
}

class Task {
  Task({
    required this.id,
    required this.title,
    this.notes = '',
    this.priority = Priority.medium,
    this.deadline,
    this.done = false,
    required this.createdAt,
  });

  final String id;
  String title;
  String notes;
  Priority priority;
  DateTime? deadline;
  bool done;
  final DateTime createdAt;

  bool get isOverdue {
    if (done || deadline == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return deadline!.isBefore(today);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'priority': priority.index,
        'deadline': deadline?.toIso8601String(),
        'done': done,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        title: j['title'] as String,
        notes: (j['notes'] ?? '') as String,
        priority: Priority.values[(j['priority'] ?? 1) as int],
        deadline: j['deadline'] == null
            ? null
            : DateTime.parse(j['deadline'] as String),
        done: (j['done'] ?? false) as bool,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

class TaskStore {
  static const _key = 'taskly.tasks.v1';

  static Future<List<Task>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> save(List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(tasks.map((t) => t.toJson()).toList()));
  }
}

String formatDate(DateTime d) {
  const m = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${m[d.month - 1]} ${d.day}, ${d.year}';
}

// ---------------------------------------------------------------- Home

enum Filter { all, active, done }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Task> _tasks = [];
  bool _loading = true;
  Filter _filter = Filter.all;

  @override
  void initState() {
    super.initState();
    TaskStore.load().then((t) {
      if (!mounted) return;
      setState(() {
        _tasks = t;
        _loading = false;
      });
    });
  }

  void _persist() => TaskStore.save(_tasks);

  List<Task> get _visible {
    final list = _tasks.where((t) {
      switch (_filter) {
        case Filter.all:
          return true;
        case Filter.active:
          return !t.done;
        case Filter.done:
          return t.done;
      }
    }).toList();
    list.sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      final p = b.priority.index.compareTo(a.priority.index);
      if (p != 0) return p;
      final ad = a.deadline ?? DateTime(9999);
      final bd = b.deadline ?? DateTime(9999);
      return ad.compareTo(bd);
    });
    return list;
  }

  Future<void> _openEditor([Task? task]) async {
    final result = await Navigator.of(context).push<Task>(MaterialPageRoute(
      builder: (_) => TaskEditor(task: task),
    ));
    if (result == null) return;
    setState(() {
      final i = _tasks.indexWhere((t) => t.id == result.id);
      if (i >= 0) {
        _tasks[i] = result;
      } else {
        _tasks.add(result);
      }
    });
    _persist();
  }

  void _toggle(Task t) {
    setState(() => t.done = !t.done);
    _persist();
  }

  void _delete(Task t) {
    final index = _tasks.indexOf(t);
    setState(() => _tasks.remove(t));
    _persist();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Deleted "${t.title}"'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() => _tasks.insert(index.clamp(0, _tasks.length), t));
            _persist();
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final total = _tasks.length;
    final done = _tasks.where((t) => t.done).length;
    final overdue = _tasks.where((t) => t.isOverdue).length;
    final progress = total == 0 ? 0.0 : done / total;
    final visible = _visible;

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_greeting(),
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 15)),
                          const SizedBox(height: 4),
                          const Text('Your tasks',
                              style: TextStyle(
                                  fontSize: 30, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 18),
                          _ProgressCard(
                              progress: progress,
                              done: done,
                              total: total,
                              overdue: overdue),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<Filter>(
                              segments: const [
                                ButtonSegment(
                                    value: Filter.all, label: Text('All')),
                                ButtonSegment(
                                    value: Filter.active,
                                    label: Text('Active')),
                                ButtonSegment(
                                    value: Filter.done, label: Text('Done')),
                              ],
                              selected: {_filter},
                              showSelectedIcon: false,
                              onSelectionChanged: (s) =>
                                  setState(() => _filter = s.first),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  if (visible.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(filter: _filter),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      sliver: SliverList.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final t = visible[i];
                          return Dismissible(
                            key: ValueKey(t.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              decoration: BoxDecoration(
                                color: Colors.red.shade400,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.white),
                            ),
                            onDismissed: (_) => _delete(t),
                            child: _TaskTile(
                              task: t,
                              onToggle: () => _toggle(t),
                              onTap: () => _openEditor(t),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New task'),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard(
      {required this.progress,
      required this.done,
      required this.total,
      required this.overdue});
  final double progress;
  final int done, total, overdue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
        ),
        boxShadow: [
          BoxShadow(
              color: _brand.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 600),
              builder: (_, v, _) => Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: v,
                    strokeWidth: 7,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                  Center(
                    child: Text('${(v * 100).round()}%',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  total == 0 ? 'No tasks yet' : '$done of $total completed',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  overdue > 0
                      ? '$overdue overdue — let\'s catch up!'
                      : total == 0
                          ? 'Tap "New task" to begin'
                          : 'You\'re on track. Keep going!',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile(
      {required this.task, required this.onToggle, required this.onTap});
  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = task;
    return Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
          child: Row(
            children: [
              IconButton(
                onPressed: onToggle,
                tooltip: t.done ? 'Mark as active' : 'Mark as done',
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: Icon(
                    t.done
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked,
                    key: ValueKey(t.done),
                    color: t.done ? _brand : Colors.grey.shade400,
                    size: 28,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: t.done ? Colors.grey : Colors.black87,
                        decoration:
                            t.done ? TextDecoration.lineThrough : null,
                      ),
                      child: Text(t.title,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                    if (t.notes.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(t.notes,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 13)),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _Chip(
                            label: t.priority.label,
                            color: t.priority.color,
                            icon: Icons.flag_rounded),
                        if (t.deadline != null)
                          _Chip(
                            label: formatDate(t.deadline!),
                            color: t.isOverdue ? Colors.red : Colors.blueGrey,
                            icon: t.isOverdue
                                ? Icons.warning_amber_rounded
                                : Icons.event_rounded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color, required this.icon});
  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter});
  final Filter filter;

  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = switch (filter) {
      Filter.all => (
          Icons.inbox_rounded,
          'A clean slate',
          'Add your first task and start making progress.'
        ),
      Filter.active => (
          Icons.celebration_rounded,
          'All caught up!',
          'No active tasks. Enjoy the moment.'
        ),
      Filter.done => (
          Icons.hourglass_empty_rounded,
          'Nothing completed yet',
          'Finished tasks will appear here.'
        ),
    };
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _brand.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 56, color: _brand),
          ),
          const SizedBox(height: 18),
          Text(title,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(body,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Editor

class TaskEditor extends StatefulWidget {
  const TaskEditor({super.key, this.task});
  final Task? task;

  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late Priority _priority;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?.title ?? '');
    _notes = TextEditingController(text: widget.task?.notes ?? '');
    _priority = widget.task?.priority ?? Priority.medium;
    _deadline = widget.task?.deadline;
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final existing = widget.task;
    final task = Task(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      notes: _notes.text.trim(),
      priority: _priority,
      deadline: _deadline,
      done: existing?.done ?? false,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    Navigator.of(context).pop(task);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit task' : 'New task'),
        backgroundColor: Colors.transparent,
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              key: const Key('titleField'),
              controller: _title,
              autofocus: !editing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Title',
                prefixIcon: Icon(Icons.edit_outlined),
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter a title'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              maxLines: 4,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Priority',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            Row(
              children: Priority.values.map((p) {
                final selected = p == _priority;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: GestureDetector(
                      onTap: () => setState(() => _priority = p),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: selected ? p.color : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color:
                                  selected ? p.color : Colors.grey.shade300),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.flag_rounded,
                                color: selected ? Colors.white : p.color),
                            const SizedBox(height: 4),
                            Text(p.label,
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.white
                                        : Colors.black87)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            const Text('Deadline',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.event_rounded, color: _brand),
                title: Text(
                    _deadline == null ? 'No deadline' : formatDate(_deadline!)),
                trailing: _deadline == null
                    ? const Icon(Icons.add)
                    : IconButton(
                        tooltip: 'Clear deadline',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _deadline = null),
                      ),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.check),
              label: Text(editing ? 'Save changes' : 'Add task'),
            ),
          ],
        ),
      ),
    );
  }
}
