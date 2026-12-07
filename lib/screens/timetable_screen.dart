import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/timetable.dart';
import '../widgets/course_card.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  static const String storageKey = 'jadwali.courses.v1';

  List<Course> _courses = <Course>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(storageKey);
    final List<Course> loaded = <Course>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        for (final dynamic item in decoded) {
          loaded.add(Course.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        // a broken save should not stop the app from opening
      }
    }
    if (!mounted) return;
    setState(() {
      _courses = loaded;
      _loading = false;
    });
  }

  Future<void> _persist() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(_courses.map((Course course) => course.toJson()).toList()),
    );
  }

  Future<void> _addCourse() async {
    final Course? course = await showModalBottomSheet<Course>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: _AddCourseSheet(existing: _courses),
        );
      },
    );
    if (course == null) return;
    setState(() => _courses = <Course>[..._courses, course]);
    await _persist();
  }

  Future<void> _delete(Course course) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('حذف المحاضرة؟'),
        content: Text('${course.name} · ${course.dayName}'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _courses = _courses
          .where((Course item) => item.id != course.id)
          .toList();
    });
    await _persist();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int today = dayIndexFromWeekday(DateTime.now().weekday);
    final List<Course> todayCourses = coursesForDay(_courses, today);

    return Scaffold(
      appBar: AppBar(
        title: const Text('جدولي'),
        actions: <Widget>[
          IconButton(
            onPressed: _addCourse,
            tooltip: 'إضافة محاضرة',
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCourse,
        icon: const Icon(Icons.add),
        label: const Text('محاضرة جديدة'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: <Widget>[
                Card(
                  elevation: 0,
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'النهارده ${arabicDays[today]}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          todayCourses.isEmpty
                              ? 'مفيش محاضرات النهارده.'
                              : '${todayCourses.length} محاضرة · ${describeMinutes(totalMinutes(todayCourses))}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (_courses.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Text(
                      'أضف أول محاضرة، وهنرتب لك الأسبوع ونمنع أي تعارض في المواعيد.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ...List<Widget>.generate(7, (int offset) {
                    final int day = (today + offset) % 7;
                    final List<Course> dayCourses =
                        coursesForDay(_courses, day);
                    if (dayCourses.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, top: 8),
                          child: Text(
                            day == today ? '${arabicDays[day]} (النهارده)' : arabicDays[day],
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ...dayCourses.map(
                          (Course course) => CourseCard(
                            course: course,
                            onDelete: () => _delete(course),
                          ),
                        ),
                      ],
                    );
                  }),
              ],
            ),
    );
  }
}

class _AddCourseSheet extends StatefulWidget {
  const _AddCourseSheet({required this.existing});

  final List<Course> existing;

  @override
  State<_AddCourseSheet> createState() => _AddCourseSheetState();
}

class _AddCourseSheetState extends State<_AddCourseSheet> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _room = TextEditingController();
  int _day = 0;
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 10, minute: 30);
  String? _error;

  @override
  void initState() {
    super.initState();
    _day = dayIndexFromWeekday(DateTime.now().weekday);
  }

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    super.dispose();
  }

  int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  void _save() {
    final String name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'اكتب اسم المادة الأول.');
      return;
    }
    final int start = _minutes(_start);
    final int end = _minutes(_end);
    if (end <= start) {
      setState(() => _error = 'وقت النهاية لازم يكون بعد وقت البداية.');
      return;
    }
    final Course candidate = Course(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      room: _room.text.trim(),
      day: _day,
      start: start,
      end: end,
    );
    final Course? clash = findConflict(widget.existing, candidate);
    if (clash != null) {
      setState(() => _error =
          'في تعارض مع ${clash.name} من ${formatTime(clash.start)} لـ ${formatTime(clash.end)}.');
      return;
    }
    Navigator.of(context).pop(candidate);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('محاضرة جديدة', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'اسم المادة',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _room,
            decoration: const InputDecoration(
              labelText: 'القاعة (اختياري)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _day,
            decoration: const InputDecoration(
              labelText: 'اليوم',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: List<DropdownMenuItem<int>>.generate(
              arabicDays.length,
              (int index) => DropdownMenuItem<int>(
                value: index,
                child: Text(arabicDays[index]),
              ),
            ),
            onChanged: (int? value) {
              if (value != null) setState(() => _day = value);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickTime(isStart: true),
                  icon: const Icon(Icons.schedule),
                  label: Text('من ${formatTime(_minutes(_start))}'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickTime(isStart: false),
                  icon: const Icon(Icons.schedule),
                  label: Text('لـ ${formatTime(_minutes(_end))}'),
                ),
              ),
            ],
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}
