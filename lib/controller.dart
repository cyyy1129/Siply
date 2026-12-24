import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'services/auth_service.dart';

/// Controls Siply's user profile, hydration records and authentication.
///
/// Firebase Authentication manages user accounts.
/// SharedPreferences temporarily stores local profile and hydration data.
/// We will connect hydration data to Firestore in the next stage.
class SiplyController extends ChangeNotifier {
  // ============================================================
  // 1. INITIALIZATION AND SERVICES
  // ============================================================

  final SharedPreferences prefs;
  final AuthService _authService;

  SiplyController(
    this.prefs, {
    AuthService? authService,
  }) : _authService = authService ?? AuthService();

  Timer? timer;

  // ============================================================
  // 2. USER INFORMATION
  // ============================================================

  String owner = '';
  String email = '';

  SiplyProfile profile = SiplyProfile();
  List<WaterEntry> entries = [];

  Uint8List? profilePhoto;

  // Firebase user information
  String? get authenticatedUid => _authService.currentUser?.uid;

  String? get authenticatedEmail => _authService.currentUser?.email;

  // User status
  bool get signedIn => owner.isNotEmpty;

  bool get guest => owner == 'guest';

  bool get canEditProfilePhoto => signedIn && !guest;

  // ============================================================
  // 3. AUTHENTICATION
  // ============================================================

  /// Register a new user using Firebase Authentication.
  Future<void> register({
    required String email,
    required String password,
    required String name,
  }) async {
    final credential = await _authService.register(
      email: email,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw StateError('Registration failed.');
    }

    // Save the user's display name in Firebase.
    if (name.trim().isNotEmpty) {
      await user.updateDisplayName(name.trim());
    }

    notifyListeners();
  }

  /// Login an existing Firebase user.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    await _authService.login(
      email: email,
      password: password,
    );

    notifyListeners();
  }

  /// Send a password reset email.
  Future<void> resetPassword({
    required String email,
  }) async {
    await _authService.resetPassword(
      email: email,
    );
  }

  /// Logout the current user.
  Future<void> logout() async {
    await save();

    // Sign out from Firebase if this is a Firebase user.
    if (_authService.currentUser?.uid == owner) {
      await _authService.logout();
    }

    await prefs.remove('siply.demo.session');

    owner = '';
    email = '';
    profile = SiplyProfile();
    entries = [];
    profilePhoto = null;

    notifyListeners();
  }

  // ============================================================
  // 4. APP SESSION INITIALIZATION
  // ============================================================

  /// Restore the user's session when the application starts.
  Future<void> init() async {
    final user = _authService.currentUser;

    if (user != null) {
      // Restore an authenticated Firebase user.
      await open(
        user.uid,
        name: user.displayName,
        emailAddress: user.email,
      );
    } else {
      // Restore local guest or demo sessions.
      final previous = prefs.getString(
        'siply.demo.session',
      );

      if (previous == 'guest' || previous == 'google-demo') {
        await open(
          previous!,
          name: previous == 'guest' ? 'Guest' : 'Siply user',
        );
      } else if (previous != null) {
        // Remove old unverified local email sessions.
        await prefs.remove('siply.demo.session');
      }
    }

    // Refresh dashboard information every 20 seconds.
    timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => notifyListeners(),
    );
  }

  // ============================================================
  // 5. USER PROFILE AND LOCAL STORAGE
  // ============================================================

  String get _key => 'siply.demo.$owner';

  String get _photoKey => 'siply.profilePhoto.$owner';

  /// Open an existing user profile or create a new one.
  Future<void> open(
    String id, {
    String? name,
    String? emailAddress,
  }) async {
    owner = id;

    email = guest || id == 'google-demo' ? '' : (emailAddress ?? id);

    profile = SiplyProfile();
    entries = [];
    profilePhoto = null;

    // Restore the user's profile photo.
    if (canEditProfilePhoto) {
      final encoded = prefs.getString(_photoKey);

      if (encoded != null) {
        try {
          profilePhoto = base64Decode(encoded);
        } catch (_) {
          profilePhoto = null;
        }
      }
    }

    // Restore saved profile and hydration records.
    final raw = prefs.getString(_key);

    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;

        profile = SiplyProfile.fromMap(
          Map<String, dynamic>.from(
            data['profile'] as Map,
          ),
        );

        entries = (data['entries'] as List)
            .map(
              (e) => WaterEntry.fromMap(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
      } catch (_) {
        profile = SiplyProfile();
        entries = [];
      }
    } else {
      profile.name = name ?? (guest ? 'Guest' : 'Siply user');
    }

    if (id == 'google-demo' && profile.name == 'Google demo user') {
      profile.name = 'Siply user';
    }

    // Remember the current session.
    await prefs.setString(
      'siply.demo.session',
      id,
    );

    notifyListeners();
  }

  /// Save the user's profile photo locally.
  Future<void> setProfilePhoto(
    Uint8List? bytes, {
    required String expectedOwner,
  }) async {
    if (!canEditProfilePhoto || owner != expectedOwner) {
      throw StateError(
        'Sign in to change your profile photo.',
      );
    }

    if (bytes != null && (bytes.isEmpty || bytes.length > 512 * 1024)) {
      throw ArgumentError(
        'Choose a smaller photo.',
      );
    }

    final key = _photoKey;

    final ok = bytes == null
        ? await prefs.remove(key)
        : await prefs.setString(
            key,
            base64Encode(bytes),
          );

    if (!ok) {
      throw StateError(
        'Unable to save profile photo.',
      );
    }

    // Ensure the user has not changed accounts.
    if (owner != expectedOwner || !canEditProfilePhoto) {
      return;
    }

    profilePhoto = bytes;

    notifyListeners();
  }

  // ============================================================
  // 6. HYDRATION TRACKING
  // ============================================================

  DateTime get now => DateTime.now();

  DateTime get today => trackingDay(now, profile.wake);

  String get todayKey => dayKey(today);

  int get dailyGoal => profile.activeGoal(now);

  int get total => sum(todayKey);

  /// Calculate the total water intake for a particular day.
  int sum(String day) {
    return entries.where((e) => e.day == day).fold(0, (a, e) => a + e.ml);
  }

  /// Get the daily hydration goal.
  int goalFor(String day) {
    return day == todayKey
        ? dailyGoal
        : (profile.dayGoals[day] ?? profile.goal);
  }

  /// Get today's hydration records.
  List<WaterEntry> get recent {
    return entries.where((e) => e.day == todayKey).toList();
  }

  /// Get the current hydration streak.
  int get currentStreak {
    var d = today;
    var n = 0;

    if (!profile.checkIns.contains(dayKey(d))) {
      d = shiftDay(d, -1);
    }

    while (profile.checkIns.contains(dayKey(d))) {
      n++;
      d = shiftDay(d, -1);
    }

    return n;
  }

  /// Calculate the longest hydration streak.
  int get longestStreak {
    final days = profile.checkIns.toList()..sort();

    int best = 0;
    int run = 0;

    DateTime? prev;

    for (final k in days) {
      final d = DateTime.parse(k);

      run = prev != null && dayKey(shiftDay(prev, 1)) == k ? run + 1 : 1;

      if (run > best) {
        best = run;
      }

      prev = d;
    }

    return best;
  }

  /// Get the current week's dates.
  List<DateTime> get week {
    final monday = shiftDay(
      today,
      1 - today.weekday,
    );

    return List.generate(
      7,
      (i) => shiftDay(monday, i),
    );
  }

  // ============================================================
  // 7. SAVE AND UPDATE HYDRATION DATA
  // ============================================================

  /// Save the user's profile and hydration records.
  Future<void> save() async {
    if (!signedIn) {
      return;
    }

    profile.dayGoals[todayKey] = dailyGoal;

    notifyListeners();

    await prefs.setString(
      _key,
      jsonEncode({
        'profile': profile.toMap(),
        'entries': entries.map((e) => e.toMap()).toList(),
      }),
    );
  }

  /// Add a new hydration record or update an existing one.
  Future<void> write({
    WaterEntry? old,
    required int ml,
    required DateTime at,
  }) async {
    if (ml <= 0 || ml > 10000) {
      throw ArgumentError(
        'Enter a valid positive amount (mL).',
      );
    }

    if (at.isAfter(
      now.add(const Duration(minutes: 1)),
    )) {
      throw ArgumentError(
        'Select a time that is not in the future.',
      );
    }

    if (old == null && profile.isFasting(now)) {
      throw StateError(
        'Fasting mode is active. '
        'You can disable it at any time to log water.',
      );
    }

    final key = old != null && old.at == at
        ? old.day
        : dayKey(trackingDay(at, profile.wake));

    final entry = WaterEntry(
      id: old?.id ?? makeId(),
      ml: ml,
      at: at,
      day: key,
    );

    // Replace an existing entry or add a new one.
    entries.removeWhere(
      (e) => e.id == entry.id,
    );

    entries.add(entry);

    // Sort records from newest to oldest.
    entries.sort(
      (a, b) => b.at.compareTo(a.at),
    );

    profile.dayGoals.putIfAbsent(
      key,
      () => dailyGoal,
    );

    await save();
  }

  /// Delete a hydration record.
  Future<void> delete(WaterEntry entry) async {
    entries.removeWhere(
      (e) => e.id == entry.id,
    );

    await save();
  }

  /// Record the user's daily hydration check-in.
  Future<void> checkIn() async {
    if (total == 0) {
      throw StateError(
        'Log at least one water entry first.',
      );
    }

    profile.checkIns.add(todayKey);

    await save();
  }

  // ============================================================
  // 8. CLEAR USER DATA
  // ============================================================

  /// Clear the current user's locally stored data.
  Future<void> clearData() async {
    await prefs.remove(_photoKey);
    await prefs.remove(_key);
    await prefs.remove('siply.demo.session');

    owner = '';
    email = '';

    profile = SiplyProfile();
    entries = [];
    profilePhoto = null;

    notifyListeners();
  }

  // ============================================================
  // 9. DISPOSE
  // ============================================================

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }
}
