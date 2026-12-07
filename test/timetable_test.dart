import 'package:flutter_test/flutter_test.dart';
import 'package:jadwali_timetable/logic/timetable.dart';

Course course({
  String id = 'a',
  String name = 'Math',
  int day = 0,
  int start = 540,
  int end = 630,
}) {
  return Course(id: id, name: name, room: '', day: day, start: start, end: end);
}

void main() {
  test('parses and formats times', () {
    expect(parseTime('09:30'), 570);
    expect(parseTime('9:05'), 545);
    expect(parseTime('24:00'), isNull);
    expect(parseTime('9:70'), isNull);
    expect(parseTime('nonsense'), isNull);
    expect(formatTime(570), '09:30');
    expect(formatTime(0), '00:00');
  });

  test('overlap only happens on the same day', () {
    final Course morning = course(id: 'a', day: 0, start: 540, end: 630);
    expect(overlaps(morning, course(id: 'b', day: 0, start: 600, end: 660)), isTrue);
    expect(overlaps(morning, course(id: 'b', day: 1, start: 600, end: 660)), isFalse);
  });

  test('back to back classes do not overlap', () {
    final Course first = course(id: 'a', start: 540, end: 630);
    final Course second = course(id: 'b', start: 630, end: 720);
    expect(overlaps(first, second), isFalse);
    expect(findConflict(<Course>[first], second), isNull);
  });

  test('findConflict returns the clashing course', () {
    final Course first = course(id: 'a', name: 'Math', start: 540, end: 630);
    final Course clash = course(id: 'b', name: 'Physics', start: 600, end: 690);
    final Course? found = findConflict(<Course>[first], clash);
    expect(found?.name, 'Math');
  });

  test('a course never conflicts with itself', () {
    final Course first = course(id: 'a', start: 540, end: 630);
    expect(findConflict(<Course>[first], first), isNull);
  });

  test('courses for a day come back sorted by start', () {
    final List<Course> all = <Course>[
      course(id: 'b', day: 0, start: 720, end: 810),
      course(id: 'a', day: 0, start: 540, end: 630),
      course(id: 'c', day: 1, start: 500, end: 560),
    ];
    final List<Course> monday = coursesForDay(all, 0);
    expect(monday.map((Course c) => c.id).toList(), <String>['a', 'b']);
  });

  test('the week starts on Saturday', () {
    expect(dayIndexFromWeekday(DateTime.saturday), 0);
    expect(dayIndexFromWeekday(DateTime.sunday), 1);
    expect(dayIndexFromWeekday(DateTime.friday), 6);
  });

  test('totals are described in hours and minutes', () {
    expect(totalMinutes(<Course>[course(start: 540, end: 630)]), 90);
    expect(describeMinutes(90), '1 ساعة و30 دقيقة');
    expect(describeMinutes(120), '2 ساعة');
    expect(describeMinutes(45), '45 دقيقة');
  });
}
