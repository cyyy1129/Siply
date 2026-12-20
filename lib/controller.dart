import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

/// Local frontend-only state. Replace the persistence/auth methods with your
/// team's repository later. No Firebase, HTTP requests or stored passwords.
class SiplyController extends ChangeNotifier {
  final SharedPreferences prefs;
  SiplyController(this.prefs);
  SiplyProfile profile = SiplyProfile();
  List<WaterEntry> entries = [];
  String owner = '';
  String email = '';
  Timer? timer;
  bool get signedIn => owner.isNotEmpty;
  bool get guest => owner == 'guest';
  DateTime get now => DateTime.now();
  DateTime get today => trackingDay(now, profile.wake);
  String get todayKey => dayKey(today);
  int get dailyGoal => profile.activeGoal(now);
  int get total => sum(todayKey);
  int sum(String day) => entries.where((e) => e.day == day).fold(0, (a,e) => a + e.ml);
  int goalFor(String day) => day == todayKey ? dailyGoal : (profile.dayGoals[day] ?? profile.goal);
  List<WaterEntry> get recent => entries.where((e) => e.day == todayKey).toList();
  String get _key => 'siply.demo.$owner';
  int get currentStreak {
    var d = today; var n = 0;
    if (!profile.checkIns.contains(dayKey(d))) d = shiftDay(d,-1);
    while (profile.checkIns.contains(dayKey(d))) { n++; d = shiftDay(d,-1); }
    return n;
  }
  int get longestStreak {
    final days = profile.checkIns.toList()..sort();
    int best = 0, run = 0; DateTime? prev;
    for (final k in days) {
      final d = DateTime.parse(k);
      run = prev != null && dayKey(shiftDay(prev,1)) == k ? run+1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }
  List<DateTime> get week {
    final monday = shiftDay(today,1-today.weekday);
    return List.generate(7,(i)=>shiftDay(monday,i));
  }

  Future<void> init() async {
    final previous = prefs.getString('siply.demo.session');
    if (previous != null && previous.isNotEmpty) await open(previous);
    timer = Timer.periodic(const Duration(seconds: 20), (_) => notifyListeners());
  }

// MOCK DATA WATER ENTRIES

Future<void> loadGuestDemoData() async {
  if (!guest) return;

  // Prevent duplicate demo records
  if (entries.any((e) => e.id.startsWith('demo_v2_'))) return;

  final p = profile;
  final now = DateTime.now();

  // 1. Demo profile
  p.name = 'Siply Demo User';
  p.gender = 'Prefer not to say';
  p.birth = '2002-05-15';
  p.height = '165';
  p.weight = '60';
  p.exercise = '1–3 days per week';
  p.complete = true;

  // 2. Hydration goals
  p.goal = 2000;
  p.fastingGoal = 1800;

  // 3. Daily routine
  p.wake = 450;
  p.sleep = 1380;
  p.breakfast = 480;
  p.lunch = 780;
  p.dinner = 1140;

  // 4. Reminder preferences
  p.reminders = true;
  p.interval = 120;
  p.reminderStart = 450;
  p.reminderEnd = 1380;

  // 5. Fasting preferences (configured but switched off)
  p.fasting = false;
  p.ramadan = false;
  p.fastStart = 350;
  p.fastEnd = 1150;

  // 6. Cup design and premium preview
  p.premium = true;
  p.cup = 'Lavender cup';
  p.cupColor = 'Lavender';

  // 7. Seven days of hydration history
  final trackingToday = today;
  const amounts = [250, 300, 500, 250, 350];

  for (int dayOffset = 0; dayOffset < 7; dayOffset++) {
    final date = shiftDay(trackingToday, -dayOffset);
    final key = dayKey(date);

    p.checkIns.add(key);
    p.dayGoals[key] = p.goal;

    for (int i = 0; i < amounts.length; i++) {
      DateTime at;

      if (dayOffset == 0) {
        // Today's records are always in the past
        at = now.subtract(Duration(minutes: (5 - i) * 10));
      } else {
        at = DateTime(
          date.year,
          date.month,
          date.day,
          9 + (i * 2),
          0,
        );
      }

      entries.add(
        WaterEntry(
          id: 'demo_v2_${key}_$i',
          ml: amounts[i],
          at: at,
          day: dayKey(trackingDay(at, p.wake)),
        ),
      );
    }
  }

  entries.sort((a, b) => b.at.compareTo(a.at));

  await save();
}

  Future<void> open(String id, {String? name}) async {
    owner = id; email = guest ? '' : id == 'google-demo' ? 'demo@example.com' : id;
    profile = SiplyProfile(); entries = [];
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String,dynamic>;
        profile = SiplyProfile.fromMap(Map<String,dynamic>.from(data['profile'] as Map));
        entries = (data['entries'] as List).map((e) => WaterEntry.fromMap(Map<String,dynamic>.from(e as Map))).toList();
      } catch (_) {
        profile = SiplyProfile(); entries = [];
      }
    } else {
      profile.name = name ?? (guest ? 'Guest' : 'Siply user');
    }

//GUEST ACC SHOW MOCK DATA
    if (guest) {
  await loadGuestDemoData();
}

    await prefs.setString('siply.demo.session', id);
    notifyListeners();
  }
  Future<void> save() async {
    if (!signedIn) return;
    profile.dayGoals[todayKey] = dailyGoal;
    notifyListeners();
    await prefs.setString(_key,jsonEncode({'profile':profile.toMap(),'entries':entries.map((e)=>e.toMap()).toList()}));
  }
  Future<void> write({WaterEntry? old, required int ml, required DateTime at}) async {
    if (ml <= 0 || ml > 10000) throw ArgumentError('Enter a valid positive amount (mL).');
    if (at.isAfter(now.add(const Duration(minutes: 1)))) throw ArgumentError('Select a time that is not in the future.');
    if (old == null && profile.isFasting(now)) throw StateError('Fasting mode is active. You can disable it at any time to log water.');
    final key = old != null && old.at == at ? old.day : dayKey(trackingDay(at,profile.wake));
    final e = WaterEntry(id:old?.id??makeId(),ml:ml,at:at,day:key);
    entries.removeWhere((x)=>x.id==e.id); entries.add(e); entries.sort((a,b)=>b.at.compareTo(a.at));
    profile.dayGoals.putIfAbsent(key,()=>dailyGoal);
    await save();
  }
  Future<void> delete(WaterEntry entry) async {
    entries.removeWhere((e)=>e.id==entry.id); await save();
  }
  Future<void> checkIn() async {
    if (total==0) throw StateError('Log at least one water entry first.');
    profile.checkIns.add(todayKey); await save();
  }
  Future<void> logout() async {
    await save();
    await prefs.remove('siply.demo.session');
    owner='';email='';profile=SiplyProfile();entries=[];notifyListeners();
  }
  Future<void> clearData() async {
    await prefs.remove(_key); await prefs.remove('siply.demo.session');
    owner='';email='';profile=SiplyProfile();entries=[];notifyListeners();
  }
  @override void dispose(){timer?.cancel();super.dispose();}
}
