import 'dart:math';

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime shiftDay(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);
int minuteOfDay(DateTime d) => d.hour * 60 + d.minute;
DateTime trackingDay(DateTime at, int wake) =>
    shiftDay(dateOnly(at), minuteOfDay(at) < wake ? -1 : 0);
bool inWindow(int minute, int start, int end) =>
    start != end && (start < end ? minute >= start && minute < end : minute >= start || minute < end);
int? parseAmount(String input, {int max = 10000}) {
  final value = int.tryParse(input.trim());
  return value != null && value > 0 && value <= max ? value : null;
}
String makeId() => '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';

class WaterEntry {
  final String id;
  final int ml;
  final DateTime at;
  final String day;
  const WaterEntry({required this.id, required this.ml, required this.at, required this.day});
  Map<String, dynamic> toMap() => {'id': id, 'ml': ml, 'at': at.toIso8601String(), 'day': day};
  factory WaterEntry.fromMap(Map<String, dynamic> m) => WaterEntry(
    id: m['id'] as String, ml: (m['ml'] as num).toInt(),
    at: DateTime.parse(m['at'] as String), day: m['day'] as String,
  );
}

class SiplyProfile {
  String name = 'Guest';
  String gender = '';
  String birth = '';
  String height = '';
  String weight = '';
  String exercise = '';
  int wake = 450, sleep = 1380, breakfast = 480, lunch = 780, dinner = 1140;
  int goal = 2000, fastingGoal = 2000, fastStart = 350, fastEnd = 1150;
  int interval = 120, reminderStart = 450, reminderEnd = 1380;
  bool complete = false, reminders = false, fasting = false, ramadan = false, premium = false;
  String cup = 'Cup', cupColor = 'Blue', language = 'en';
  String ramadanStart = '', ramadanEnd = '';
  final Set<String> checkIns = {};
  final Map<String, int> dayGoals = {};
  Map<String, dynamic> toMap() => {
    'name': name, 'gender': gender, 'birth': birth, 'height': height, 'weight': weight,
    'exercise': exercise, 'wake': wake, 'sleep': sleep, 'breakfast': breakfast,
    'lunch': lunch, 'dinner': dinner, 'goal': goal, 'fastingGoal': fastingGoal,
    'fastStart': fastStart, 'fastEnd': fastEnd, 'interval': interval,
    'reminderStart': reminderStart, 'reminderEnd': reminderEnd, 'complete': complete,
    'reminders': reminders, 'fasting': fasting, 'ramadan': ramadan, 'premium': premium,
    'cup': cup, 'cupColor': cupColor, 'language': language, 'ramadanStart': ramadanStart,
    'ramadanEnd': ramadanEnd, 'checkIns': checkIns.toList(), 'dayGoals': dayGoals,
  };
  factory SiplyProfile.fromMap(Map<String, dynamic> m) {
    final p = SiplyProfile();
    String s(String k, String d) => m[k] is String ? m[k] as String : d;
    int i(String k, int d) => m[k] is num ? (m[k] as num).toInt() : d;
    bool b(String k) => m[k] == true;
    p.name=s('name','Guest'); p.gender=s('gender',''); p.birth=s('birth','');
    p.height=s('height',''); p.weight=s('weight',''); p.exercise=s('exercise','');
    p.wake=i('wake',450); p.sleep=i('sleep',1380); p.breakfast=i('breakfast',480);
    p.lunch=i('lunch',780); p.dinner=i('dinner',1140); p.goal=i('goal',2000);
    p.fastingGoal=i('fastingGoal',2000); p.fastStart=i('fastStart',350); p.fastEnd=i('fastEnd',1150);
    p.interval=i('interval',120); p.reminderStart=i('reminderStart',450); p.reminderEnd=i('reminderEnd',1380);
    p.complete=b('complete'); p.reminders=b('reminders'); p.fasting=b('fasting'); p.ramadan=b('ramadan');
    p.premium=b('premium'); p.cup=s('cup','Cup'); p.cupColor=s('cupColor','Blue');
    p.language=s('language','en'); p.ramadanStart=s('ramadanStart',''); p.ramadanEnd=s('ramadanEnd','');
    p.checkIns.addAll((m['checkIns'] as List? ?? []).whereType<String>());
    final goals = m['dayGoals'] as Map? ?? {};
    for (final e in goals.entries) { if (e.value is num) p.dayGoals[e.key.toString()] = (e.value as num).toInt(); }
    return p;
  }
  SiplyProfile();
  bool inRamadan(DateTime now) {
    final start = DateTime.tryParse(ramadanStart), end = DateTime.tryParse(ramadanEnd);
    if (start == null || end == null) return false;
    final d = dateOnly(now);
    return !d.isBefore(start) && !d.isAfter(end);
  }
  bool fastingMode(DateTime now) => fasting || (ramadan && inRamadan(now));
  bool isFasting(DateTime now) => fastingMode(now) && inWindow(minuteOfDay(now), fastStart, fastEnd);
  int activeGoal(DateTime now) => fastingMode(now) ? fastingGoal : goal;
  int? age(DateTime now) {
    final d=DateTime.tryParse(birth); if(d==null) return null;
    return now.year-d.year-((now.month<d.month || (now.month==d.month && now.day<d.day))?1:0);
  }
  bool birthday(DateTime now) { final d=DateTime.tryParse(birth); return d!=null && d.month==now.month && d.day==now.day; }
}
