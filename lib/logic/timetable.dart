/// The timetable rules, kept out of the widgets so they can be tested alone.
library;

const List<String> arabicDays = <String>[
  'السبت',
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
];

class Course {
  const Course({
    required this.id,
    required this.name,
    required this.room,
    required this.day,
    required this.start,
    required this.end,
  });

  final String id;
  final String name;
  final String room;

  /// 0 is Saturday, 6 is Friday.
  final int day;

  /// Minutes from midnight.
  final int start;
  final int end;

  String get dayName => arabicDays[day];

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'room': room,
        'day': day,
        'start': start,
        'end': end,
      };

  factory Course.fromJson(Map<String, dynamic> json) => Course(
        id: json['id'] as String,
        name: json['name'] as String,
        room: (json['room'] as String?) ?? '',
        day: json['day'] as int,
        start: json['start'] as int,
        end: json['end'] as int,
      );
}

/// "09:30" becomes 570. Returns null when the text is not a time.
int? parseTime(String raw) {
  final List<String> parts = raw.trim().split(':');
  if (parts.length != 2) return null;
  final int? hour = int.tryParse(parts[0]);
  final int? minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return hour * 60 + minute;
}

/// 570 becomes "09:30".
String formatTime(int minutes) {
  final String hour = (minutes ~/ 60).toString().padLeft(2, '0');
  final String minute = (minutes % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}

bool overlaps(Course a, Course b) {
  if (a.day != b.day) return false;
  return a.start < b.end && b.start < a.end;
}

/// The first course in [existing] that clashes with [candidate], or null.
Course? findConflict(List<Course> existing, Course candidate) {
  for (final Course course in existing) {
    if (course.id == candidate.id) continue;
    if (overlaps(course, candidate)) return course;
  }
  return null;
}

List<Course> coursesForDay(List<Course> courses, int day) {
  final List<Course> dayCourses =
      courses.where((Course course) => course.day == day).toList();
  dayCourses.sort((Course a, Course b) => a.start.compareTo(b.start));
  return dayCourses;
}

/// Saturday is 0 here, while DateTime.saturday is 6.
int dayIndexFromWeekday(int weekday) => (weekday + 1) % 7;

int totalMinutes(List<Course> courses) => courses.fold<int>(
      0,
      (int total, Course course) => total + (course.end - course.start),
    );

String describeMinutes(int minutes) {
  final int hours = minutes ~/ 60;
  final int rest = minutes % 60;
  if (hours == 0) return '$rest دقيقة';
  if (rest == 0) return '$hours ساعة';
  return '$hours ساعة و$rest دقيقة';
}
