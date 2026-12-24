import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'controller.dart';
import 'models.dart';
import 'theme.dart';
import 'localization.dart';
import 'widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SplashPage extends StatefulWidget {
  final VoidCallback onDone;
  const SplashPage({super.key, required this.onDone});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController motion;
  bool started = false;
  @override
  void initState() {
    super.initState();
    motion = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2100))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) widget.onDone();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (MediaQuery.of(context).disableAnimations) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDone();
      });
    } else {
      motion.forward();
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: Container(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
              Color(0xFFECE7F9),
              Color(0xFFEFF2FA),
              Color(0xFFE6F3EF)
            ])),
        child: SafeArea(
            child: LayoutBuilder(
                builder: (_, box) => AnimatedBuilder(
                    animation: motion,
                    builder: (_, __) {
                      final t = motion.value;
                      final drop = Curves.easeIn
                          .transform((t / .38).clamp(0.0, 1.0).toDouble());
                      final ripple =
                          ((t - .34) / .29).clamp(0.0, 1.0).toDouble();
                      final logo = ((t - .50) / .26).clamp(0.0, 1.0).toDouble();
                      return SizedBox.expand(
                          child: Stack(alignment: Alignment.center, children: [
                        if (t < .52)
                          Positioned(
                              top: math.max(
                                  0, (box.maxHeight * .43 - 35) * drop),
                              child: Opacity(
                                  opacity:
                                      (1 - ripple).clamp(0.0, 1.0).toDouble(),
                                  child: const Mascot(size: 54))),
                        if (t > .34 && t < .69)
                          Positioned(
                              top: box.maxHeight * .46,
                              child: Opacity(
                                  opacity: 1 - ripple,
                                  child: Container(
                                      width: 32 + 210 * ripple,
                                      height: 9 + 60 * ripple,
                                      decoration: BoxDecoration(
                                          border: Border.all(
                                              color: SiplyColors.primary,
                                              width: 2),
                                          borderRadius:
                                              BorderRadius.circular(150))))),
                        Opacity(
                            opacity: logo,
                            child: Transform.scale(
                                scale: .78 + .22 * logo,
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const BrandEmblem(size: 162),
                                      const SizedBox(height: 12),
                                      Text('Siply',
                                          style: Theme.of(context)
                                              .textTheme
                                              .displaySmall
                                              ?.copyWith(
                                                  fontSize: 46,
                                                  color:
                                                      SiplyColors.primaryDark)),
                                    ]))),
                      ]));
                    }))),
      ));
}

class AuthPage extends StatefulWidget {
  final SiplyController controller;
  const AuthPage({super.key, required this.controller});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  String mode = 'login';
  bool obscure = true, working = false;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  void change(String m) {
    setState(() {
      mode = m;
      password.clear();
      confirm.clear();
    });
  }

  String? validateEmail(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
          ? null
          : 'Enter a valid email address';
  String authErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Your password is too weak.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'Check your internet connection.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  Future<void> enter({String? guest}) async {
    if (working) return;

    if (guest == null && !(form.currentState?.validate() ?? false)) {
      return;
    }

    // Keep Google demo separate from real authentication.
    if (guest == 'google-demo') {
      password.clear();
      confirm.clear();

      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Google sign-in unavailable'),
          content: const Text(
            'Google authentication is not connected yet. '
            'You can continue with a local demo profile.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Continue locally'),
            ),
          ],
        ),
      );

      if (!mounted || proceed != true) return;
    }

    setState(() => working = true);

    try {
      if (guest == 'guest') {
        // Preserve guest functionality.
        await widget.controller.open(
          'guest',
          name: 'Guest',
        );
      } else if (guest == 'google-demo') {
        await widget.controller.open(
          'google-demo',
          name: 'Siply user',
        );
      } else if (mode == 'reset') {
        // Firebase password reset.
        await widget.controller.resetPassword(
          email: email.text.trim(),
        );

        if (!mounted) return;

        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Check your email'),
            content: const Text(
              'If an account exists for this email, '
              'Firebase will send a password reset link.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );

        if (mounted) change('login');
      } else {
        // Firebase registration.
        if (mode == 'register') {
          await widget.controller.register(
            email: email.text.trim(),
            password: password.text,
            name: name.text.trim(),
          );
        } else {
          // Firebase login.
          await widget.controller.login(
            email: email.text.trim(),
            password: password.text,
          );
        }

        final uid = widget.controller.authenticatedUid;

        if (uid == null) {
          throw StateError('Firebase user was not returned.');
        }

        // Open the authenticated user's Siply profile.
        await widget.controller.open(
          uid,
          name: mode == 'register' ? name.text.trim() : null,
          emailAddress: widget.controller.authenticatedEmail,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authErrorMessage(e)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Something went wrong. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => working = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final registration = mode == 'register',
        reset = mode == 'reset',
        login = mode == 'login';
    return Scaffold(
        body: SafeArea(child: LayoutBuilder(builder: (context, box) {
      final compact = box.maxHeight < 650;
      return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, compact ? 12 : 28, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 446),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: Duration(
                        milliseconds:
                            MediaQuery.of(context).disableAnimations ? 0 : 470),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, child) => Opacity(
                        opacity: t,
                        child: Transform.translate(
                            offset: Offset(0, 12 * (1 - t)), child: child)),
                    child: Form(
                        key: form,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!login)
                                Align(
                                    alignment: Alignment.centerLeft,
                                    child: IconButton(
                                        onPressed: () => change('login'),
                                        icon: const Icon(
                                            Icons.arrow_back_rounded),
                                        tooltip: 'Back to login')),
                              if (login) ...[
                                Center(
                                    child:
                                        BrandEmblem(size: compact ? 112 : 154)),
                                const SizedBox(height: 4),
                                Text('Siply',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .displaySmall
                                        ?.copyWith(
                                            fontSize: 44,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -2.2,
                                            color: SiplyColors.primaryDark)),
                              ] else
                                Heading(
                                    registration
                                        ? 'Create account'
                                        : 'Reset password',
                                    subtitle: reset
                                        ? 'Enter your email address.'
                                        : null),
                              SizedBox(height: compact ? 18 : 24),
                              Surface(
                                blur: true,
                                radius: 27,
                                padding: EdgeInsets.all(compact ? 16 : 22),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (registration) ...[
                                        TextFormField(
                                            controller: name,
                                            decoration: const InputDecoration(
                                                labelText: 'Name',
                                                prefixIcon: Icon(Icons
                                                    .person_outline_rounded)),
                                            validator: (v) =>
                                                v == null || v.trim().isEmpty
                                                    ? 'Enter your name'
                                                    : null),
                                        const SizedBox(height: 12)
                                      ],
                                      TextFormField(
                                          controller: email,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          decoration: const InputDecoration(
                                              labelText: 'Email',
                                              prefixIcon: Icon(
                                                  Icons.mail_outline_rounded)),
                                          validator: validateEmail),
                                      if (!reset) ...[
                                        const SizedBox(height: 12),
                                        TextFormField(
                                            controller: password,
                                            obscureText: obscure,
                                            decoration: InputDecoration(
                                                labelText: 'Password',
                                                prefixIcon: const Icon(
                                                    Icons.lock_outline_rounded),
                                                suffixIcon: IconButton(
                                                    onPressed: () => setState(
                                                        () =>
                                                            obscure = !obscure),
                                                    icon: Icon(obscure
                                                        ? Icons
                                                            .visibility_off_outlined
                                                        : Icons
                                                            .visibility_outlined),
                                                    tooltip:
                                                        'Show or hide password')),
                                            validator: (v) => (v?.length ?? 0) <
                                                    6
                                                ? 'Use at least 6 characters'
                                                : null),
                                      ],
                                      if (registration) ...[
                                        const SizedBox(height: 12),
                                        TextFormField(
                                            controller: confirm,
                                            obscureText: true,
                                            decoration: const InputDecoration(
                                                labelText: 'Confirm password'),
                                            validator: (v) => v != password.text
                                                ? 'Passwords do not match'
                                                : null)
                                      ],
                                      if (login)
                                        Align(
                                            alignment: Alignment.centerRight,
                                            child: TextButton(
                                                onPressed: () =>
                                                    change('reset'),
                                                child: const Text(
                                                    'Forgot password?'))),
                                      const SizedBox(height: 12),
                                      FilledButton(
                                          onPressed:
                                              working ? null : () => enter(),
                                          child: Text(registration
                                              ? 'Create account'
                                              : reset
                                                  ? 'Send reset link'
                                                  : 'Log in')),
                                      if (login) ...[
                                        const SizedBox(height: 12),
                                        OutlinedButton.icon(
                                            onPressed: working
                                                ? null
                                                : () =>
                                                    enter(guest: 'google-demo'),
                                            icon: const GoogleBrandIcon(),
                                            label: const Text(
                                                'Continue with Google')),
                                        const SizedBox(height: 10),
                                        OutlinedButton(
                                            onPressed: working
                                                ? null
                                                : () => enter(guest: 'guest'),
                                            child: const Text(
                                                'Continue as guest')),
                                        Wrap(
                                            alignment: WrapAlignment.center,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              const Text(
                                                  'Don’t have an account?'),
                                              TextButton(
                                                  onPressed: () =>
                                                      change('register'),
                                                  child: const Text(
                                                      'Register now'))
                                            ]),
                                      ] else
                                        TextButton(
                                            onPressed: () => change('login'),
                                            child: const Text('Back to login')),
                                    ]),
                              ),
                            ])),
                  ))));
    })));
  }
}

/// Multicolour Google G, drawn on the original square 18-unit vector grid.
/// No image asset, package, or network request is needed.
class GoogleBrandIcon extends StatelessWidget {
  final double size;
  const GoogleBrandIcon({super.key, this.size = 20});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
            dimension: size,
            child: const CustomPaint(painter: _GoogleBrandPainter())),
      );
}

class _GoogleBrandPainter extends CustomPainter {
  const _GoogleBrandPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 18, size.height / 18);
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final red = Path()
      ..moveTo(9, 3.5782)
      ..cubicTo(10.3214, 3.5782, 11.5077, 4.0323, 12.4418, 4.9232)
      ..lineTo(15.0236, 2.3414)
      ..cubicTo(13.4632, .8909, 11.4259, 0, 9, 0)
      ..cubicTo(5.4818, 0, 2.4382, 2.0168, .9573, 4.9573)
      ..lineTo(3.9627, 7.2891)
      ..cubicTo(4.6718, 5.1614, 6.6559, 3.5782, 9, 3.5782)
      ..close();
    canvas.drawPath(red, paint..color = const Color(0xFFEA4335));
    final yellow = Path()
      ..moveTo(3.9627, 10.7109)
      ..cubicTo(3.7827, 10.1709, 3.6791, 9.5941, 3.6791, 9)
      ..cubicTo(3.6791, 8.4059, 3.7827, 7.8291, 3.9627, 7.2891)
      ..lineTo(.9573, 4.9573)
      ..cubicTo(.3482, 6.1732, 0, 7.5482, 0, 9)
      ..cubicTo(0, 10.4518, .3482, 11.8268, .9573, 13.0427)
      ..lineTo(3.9627, 10.7109)
      ..close();
    canvas.drawPath(yellow, paint..color = const Color(0xFFFBBC05));
    final green = Path()
      ..moveTo(9, 18)
      ..cubicTo(11.43, 18, 13.4673, 17.1941, 14.9564, 15.82)
      ..lineTo(12.0477, 13.5618)
      ..cubicTo(11.2418, 14.1018, 10.2109, 14.4218, 9, 14.4218)
      ..cubicTo(6.6559, 14.4218, 4.6718, 12.8386, 3.9627, 10.7109)
      ..lineTo(.9573, 13.0427)
      ..cubicTo(2.4382, 15.9832, 5.4818, 18, 9, 18)
      ..close();
    canvas.drawPath(green, paint..color = const Color(0xFF34A853));
    final blue = Path()
      ..moveTo(17.64, 9.2045)
      ..cubicTo(17.64, 8.5663, 17.5827, 7.9527, 17.4764, 7.3636)
      ..lineTo(9, 7.3636)
      ..lineTo(9, 10.8454)
      ..lineTo(13.8436, 10.8454)
      ..cubicTo(13.635, 11.9704, 13.0009, 12.9236, 12.0477, 13.5618)
      ..lineTo(14.9564, 15.82)
      ..cubicTo(16.6591, 14.2523, 17.64, 11.9445, 17.64, 9.2045)
      ..close();
    canvas.drawPath(blue, paint..color = const Color(0xFF4285F4));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GoogleBrandPainter oldDelegate) => false;
}

class CupChoices extends StatelessWidget {
  final String selected;
  final bool premium;
  final ValueChanged<String> onChoose;
  final VoidCallback onLocked;
  const CupChoices(
      {super.key,
      required this.selected,
      required this.premium,
      required this.onChoose,
      required this.onLocked});
  @override
  Widget build(BuildContext context) {
    const designs = ['Cup', 'Tumbler', 'Lavender cup', 'Mint tumbler'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (int row = 0; row < 2; row++) ...[
        if (row == 1) ...[
          const SizedBox(height: 15),
          Text(tr(context, 'Premium designs'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 9)
        ],
        Row(
            children: List.generate(2, (col) {
          final title = designs[row * 2 + col];
          final locked = row == 1 && !premium;
          final active = selected == title;
          return Expanded(
              child: Padding(
                  padding: EdgeInsets.only(
                      right: col == 0 ? 6 : 0, left: col == 1 ? 6 : 0),
                  child: Surface(
                    color: active ? SiplyColors.lavenderLight : Colors.white,
                    padding: const EdgeInsets.all(12),
                    onTap: locked ? onLocked : () => onChoose(title),
                    child: Column(children: [
                      Align(
                          alignment: Alignment.centerRight,
                          child: Icon(
                              locked
                                  ? Icons.lock_outline_rounded
                                  : active
                                      ? Icons.check_circle_rounded
                                      : Icons.circle_outlined,
                              size: 20,
                              color: SiplyColors.primary)),
                      WaterCup(progress: .60, design: title, height: 120),
                      const SizedBox(height: 4),
                      Text(title,
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center),
                      Text(row == 0 ? 'Free' : 'Premium',
                          style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  )));
        })),
      ],
    ]);
  }
}

class OnboardingPage extends StatefulWidget {
  final SiplyController controller;
  const OnboardingPage({super.key, required this.controller});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int step = 0;
  String? error;
  late final SiplyProfile draft;
  late final TextEditingController username, height, weight, goal;
  late final int suggestedGoal;
  // Schedule values in SiplyProfile must remain usable for the tracking day
  // and reminders. Track explicit choices separately from those defaults.
  final Set<String> confirmedTimes = {};
  final SiplyProfile defaults = SiplyProfile();

  @override
  void initState() {
    super.initState();
    draft = SiplyProfile.fromMap(widget.controller.profile.toMap());
    suggestedGoal = draft.goal;
    final existingName = draft.name.trim();
    // Reuse a registration name, but do not treat generic defaults as answers.
    username = TextEditingController(
        text: existingName == 'Guest' || existingName == 'Siply user'
            ? ''
            : existingName);
    height = TextEditingController(text: draft.height);
    weight = TextEditingController(text: draft.weight);
    goal = TextEditingController(text: draft.goal.toString());
  }

  @override
  void dispose() {
    username.dispose();
    height.dispose();
    weight.dispose();
    goal.dispose();
    super.dispose();
  }

  void message(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  void showError(String s) => setState(() => error = s);
  void clearError() {
    if (error != null) setState(() => error = null);
  }

  String? positiveNumberError(String input, String label) {
    if (input.trim().isEmpty) return 'Please enter your $label.';
    final value = double.tryParse(input.trim());
    if (value == null || !value.isFinite || value <= 0)
      return 'Enter a valid positive $label.';
    return null;
  }

  String? validateStep() {
    switch (step) {
      case 0:
        return username.text.trim().isEmpty
            ? 'Please enter your username.'
            : null;
      case 1:
        return draft.gender.isEmpty ? 'Please select your gender.' : null;
      case 2:
        final date = DateTime.tryParse(draft.birth);
        return date == null ||
                date.isAfter(DateTime.now()) ||
                date.isBefore(DateTime(1900))
            ? 'Please select a valid birth date.'
            : null;
      case 3:
        return positiveNumberError(height.text, 'height');
      case 4:
        return positiveNumberError(weight.text, 'weight');
      case 5:
        return !confirmedTimes.contains('wake')
            ? 'Please select your wake-up time.'
            : null;
      case 6:
        return !confirmedTimes.contains('sleep')
            ? 'Please select your sleep time.'
            : null;
      case 7:
        return !confirmedTimes.containsAll(['breakfast', 'lunch', 'dinner'])
            ? 'Please select all three meal times, or skip for now.'
            : null;
      case 8:
        return draft.exercise.isEmpty
            ? 'Please select your exercise frequency.'
            : null;
      case 9:
        return parseAmount(goal.text) == null
            ? 'Enter a valid daily goal in mL.'
            : null;
      default:
        return null;
    }
  }

  // Skipping a question clears any answer entered on that step. The schedule
  // falls back to the original app defaults, not a user-confirmed time.
  void skipStep() {
    switch (step) {
      case 0:
        username.clear();
        draft.name = 'Guest';
        break;
      case 1:
        draft.gender = '';
        break;
      case 2:
        draft.birth = '';
        break;
      case 3:
        height.clear();
        draft.height = '';
        break;
      case 4:
        weight.clear();
        draft.weight = '';
        break;
      case 5:
        confirmedTimes.remove('wake');
        draft.wake = defaults.wake;
        draft.reminderStart = defaults.reminderStart;
        break;
      case 6:
        confirmedTimes.remove('sleep');
        draft.sleep = defaults.sleep;
        draft.reminderEnd = defaults.reminderEnd;
        break;
      case 7:
        confirmedTimes.removeAll(['breakfast', 'lunch', 'dinner']);
        draft.breakfast = defaults.breakfast;
        draft.lunch = defaults.lunch;
        draft.dinner = defaults.dinner;
        break;
      case 8:
        draft.exercise = '';
        break;
    }
  }

  Future<void> next({bool skip = false}) async {
    FocusScope.of(context).unfocus();
    if (skip && step < 9 && (step != 0 || widget.controller.guest)) {
      setState(() {
        skipStep();
        error = null;
        step++;
      });
      return;
    }
    final issue = validateStep();
    if (issue != null) {
      showError(issue);
      return;
    }
    if (step == 0) draft.name = username.text.trim();
    if (step == 3) draft.height = height.text.trim();
    if (step == 4) draft.weight = weight.text.trim();
    if (step == 9) draft.goal = parseAmount(goal.text)!;
    if (step == 11) {
      draft.complete = true;
      widget.controller.profile = draft;
      await widget.controller.save();
      return;
    }
    setState(() {
      error = null;
      step++;
    });
  }

  Widget options(
          List<String> list, String selected, ValueChanged<String> onSelect) =>
      Column(
          children: list
              .map((value) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Semantics(
                    selected: selected == value,
                    child: Surface(
                      color: selected == value
                          ? SiplyColors.lavenderLight
                          : Colors.white,
                      onTap: () => setState(() {
                        onSelect(selected == value ? '' : value);
                        error = null;
                      }),
                      child: Row(children: [
                        Expanded(
                            child: Text(value,
                                style:
                                    Theme.of(context).textTheme.titleMedium)),
                        Icon(
                            selected == value
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            color: SiplyColors.primary)
                      ]),
                    ),
                  )))
              .toList());
  Widget timeField(
          String key, String label, int current, ValueChanged<int> set) =>
      ActionRow(
        icon: Icons.schedule_rounded,
        title: label,
        subtitle: confirmedTimes.contains(key)
            ? fmtTime(context, current)
            : 'Select a time',
        onTap: () async {
          final t = await chooseTime(context, current);
          if (t != null && mounted)
            setState(() {
              set(t);
              confirmedTimes.add(key);
              error = null;
            });
        },
      );
  @override
  Widget build(BuildContext context) {
    final heads = [
      'What is your username?',
      'What is your gender?',
      'When is your birthday?',
      'What is your height?',
      'What is your weight?',
      'When do you wake up?',
      'When do you sleep?',
      'When do you eat?',
      'How often do you exercise?',
      'Your hydration goal',
      'Choose your cup',
      'All set!'
    ];
    final sub = [
      'Choose the name displayed on your Siply profile.',
      'Choose the option that suits you.',
      'Used for age and a private birthday greeting only.',
      'Enter your height in centimetres.',
      'Enter your weight in kilograms.',
      'A new tracking day starts at this time. Skip to use the default.',
      'Reminders can be set around your routine. Skip to use the default.',
      'Select all three meal times, or skip to keep the default schedule.',
      'Select your usual weekly activity.',
      'Review the suggested goal or set your own daily target.',
      'Choose the container shown on Home.',
      'Your preferences are ready.'
    ];
    Widget body;
    switch (step) {
      case 0:
        body = TextField(
          controller: username,
          onChanged: (_) => clearError(),
          keyboardType: TextInputType.name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => next(),
          decoration: const InputDecoration(
            labelText: 'Username',
            hintText: 'Enter your username',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
        );
        break;
      case 1:
        body = options(['Male', 'Female', 'Prefer not to say'], draft.gender,
            (x) => draft.gender = x);
        break;
      case 2:
        body = ActionRow(
            icon: Icons.cake_outlined,
            title: 'Birth date',
            subtitle: draft.birth.isEmpty
                ? 'Select a date'
                : shortDate(DateTime.parse(draft.birth)),
            onTap: () async {
              final now = DateTime.now();
              final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.tryParse(draft.birth) ??
                      DateTime(now.year - 20, now.month, now.day),
                  firstDate: DateTime(1900),
                  lastDate: now);
              if (date != null && mounted)
                setState(() {
                  draft.birth = dayKey(date);
                  error = null;
                });
            });
        break;
      case 3:
        body = TextField(
            controller: height,
            onChanged: (_) => clearError(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration:
                const InputDecoration(labelText: 'Height', suffixText: 'cm'));
        break;
      case 4:
        body = TextField(
            controller: weight,
            onChanged: (_) => clearError(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration:
                const InputDecoration(labelText: 'Weight', suffixText: 'kg'));
        break;
      case 5:
        body = timeField('wake', 'Wake-up time', draft.wake, (x) {
          draft.wake = x;
          draft.reminderStart = x;
        });
        break;
      case 6:
        body = timeField('sleep', 'Sleep time', draft.sleep, (x) {
          draft.sleep = x;
          draft.reminderEnd = x;
        });
        break;
      case 7:
        body = Column(children: [
          timeField('breakfast', 'Breakfast', draft.breakfast,
              (x) => draft.breakfast = x),
          const SizedBox(height: 10),
          timeField('lunch', 'Lunch', draft.lunch, (x) => draft.lunch = x),
          const SizedBox(height: 10),
          timeField('dinner', 'Dinner', draft.dinner, (x) => draft.dinner = x)
        ]);
        break;
      case 8:
        body = options([
          'Every day',
          '4–6 days per week',
          '1–3 days per week',
          'Occasionally',
          'Never'
        ], draft.exercise, (x) => draft.exercise = x);
        break;
      case 9:
        body =
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Surface(
              color: SiplyColors.blueLight,
              child: Column(children: [
                const Icon(Icons.auto_awesome_rounded,
                    size: 42, color: SiplyColors.primary),
                const SizedBox(height: 6),
                Text('Suggested daily goal',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center),
                Text('${number(suggestedGoal)} mL',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 5),
                Text(
                    'AI recommendations will use your profile and routine when available. For now, this is a default tracking target.',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center),
              ])),
          const SizedBox(height: 14),
          Text('Prefer a different goal? Enter your own daily target below.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          TextField(
              controller: goal,
              onChanged: (_) => clearError(),
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: 'Daily goal',
                  suffixText: 'mL',
                  suffixIcon: IconButton(
                      icon: const Icon(Icons.restart_alt_rounded),
                      tooltip: 'Use suggested goal',
                      onPressed: () {
                        goal.text = suggestedGoal.toString();
                        clearError();
                      }))),
        ]);
        break;
      case 10:
        body = CupChoices(
            selected: draft.cup,
            premium: draft.premium,
            onChoose: (x) => setState(() => draft.cup = x),
            onLocked: () => message(
                'Premium designs are available in Siply Premium after setup.'));
        break;
      default:
        body = Column(children: [
          const Mascot(size: 104),
          const SizedBox(height: 10),
          Text('${number(draft.goal)} mL daily goal',
              style: Theme.of(context).textTheme.titleLarge),
          WaterCup(progress: .52, design: draft.cup, height: 200)
        ]);
    }
    return Scaffold(
        body: SafeArea(
            child: PageBody(key: ValueKey('ob-$step'), children: [
      Row(children: [
        IconButton(
            onPressed: () async {
              if (step > 0)
                setState(() {
                  step--;
                  error = null;
                });
              else
                await widget.controller.logout();
            },
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back'),
        const Spacer(),
        Text(step < 9 ? 'Step ${step + 1} of 9' : 'Setup ${step - 8} of 3',
            style: Theme.of(context).textTheme.bodySmall),
      ]),
      Row(
          children: List.generate(
              9,
              (i) => Expanded(
                  child: Container(
                      height: 5,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                          color: i <= step
                              ? SiplyColors.primary
                              : SiplyColors.border,
                          borderRadius: BorderRadius.circular(5)))))),
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        IconTile(
            size: 64,
            color: SiplyColors.lavenderLight,
            icon: const [
              Icons.badge_outlined,
              Icons.person_outline_rounded,
              Icons.cake_outlined,
              Icons.height_rounded,
              Icons.monitor_weight_outlined,
              Icons.wb_sunny_outlined,
              Icons.bedtime_outlined,
              Icons.restaurant_outlined,
              Icons.directions_run_rounded,
              Icons.flag_outlined,
              Icons.local_drink_outlined,
              Icons.check_circle_outline_rounded
            ][step]),
        const SizedBox(width: 14),
        Expanded(child: Heading(heads[step], subtitle: sub[step])),
      ]),
      const SizedBox(height: 4),
      TweenAnimationBuilder<double>(
        key: ValueKey('step-motion-$step'),
        tween: Tween<double>(begin: 0, end: 1),
        duration: Duration(
            milliseconds: MediaQuery.of(context).disableAnimations ? 0 : 300),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
                offset: Offset(10 * (1 - t), 0), child: child)),
        child: body,
      ),
      if (error != null)
        Semantics(
            liveRegion: true,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.error_outline_rounded,
                  size: 20, color: Theme.of(context).colorScheme.error),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(error!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.error))),
            ])),
      const SizedBox(height: 8),
      FilledButton(
          onPressed: () => next(),
          child: Text(tr(
              context,
              step == 11
                  ? 'Start using Siply'
                  : step == 9
                      ? 'Confirm goal'
                      : step == 10
                          ? 'Continue'
                          : 'Next'))),
      if (step < 9 && (step != 0 || widget.controller.guest))
        OutlinedButton(
            onPressed: () => next(skip: true),
            child: Text(tr(context, 'Skip for now'))),
    ])));
  }
}
