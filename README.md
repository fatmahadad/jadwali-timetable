# Jadwali — جدولي

A university timetable that keeps the week straight and refuses to let two classes sit on top of each other.

## What it does

- Add a class with its name, room, day, start and end time.
- The app checks the whole week before saving and refuses an overlapping class, naming the one it clashes with and its time. Classes that sit back to back are allowed.
- The week starts on Saturday, the way the week runs here, and opens on today: how many classes are on, and how long they add up to.
- The rest of the week follows in order, each day's classes sorted by start time, with a delete on every card.
- Everything is saved on the device with `shared_preferences`, so the timetable is still there next time.

## Built with

Flutter and Dart. The rules live in `lib/logic/timetable.dart` so they can be tested without the UI: time parsing, overlap detection, the conflict search, sorting and the totals.

```
lib/main.dart                      the app and the right-to-left wrapper
lib/logic/timetable.dart           the course model, times, overlaps, sorting
lib/screens/timetable_screen.dart  the week view and the add-class sheet
lib/widgets/course_card.dart       one class on the board
test/timetable_test.dart           tests for the rules
```

## Running it

```
flutter test
flutter run -d chrome
```

The web build is deployed to GitHub Pages by the workflow in `.github/workflows/main.yml`.
