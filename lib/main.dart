
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controller.dart';
import 'entry_pages.dart';
import 'firebase_options.dart';
import 'shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final controller = SiplyController(
    await SharedPreferences.getInstance(),
  );

  await controller.init();

  runApp(SiplyApp(controller: controller));
}

class SiplyApp extends StatefulWidget {
  final SiplyController controller;

  const SiplyApp({
    super.key,
    required this.controller,
  });

  @override
  State<SiplyApp> createState() => _SiplyAppState();
}

class _SiplyAppState extends State<SiplyApp> {
  bool splash = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(update);
  }

  void update() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(update);
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return MaterialApp(
      title: 'Siply',
      debugShowCheckedModeBanner: false,
      theme: siplyTheme(),
      builder: (context, child) => SiplyBackdrop(
        child: child ?? const SizedBox.expand(),
      ),
      locale: Locale(c.profile.language),
      supportedLocales: const [
        Locale('en'),
        Locale('ms'),
        Locale('zh'),
      ],
      localizationsDelegates:
          GlobalMaterialLocalizations.delegates,
      home: splash
          ? SplashPage(
              onDone: () => setState(() => splash = false),
            )
          : !c.signedIn
              ? AuthPage(controller: c)
              : !c.profile.complete
                  ? OnboardingPage(
                      controller: c,
                      key: ValueKey(c.owner),
                    )
                  : SiplyShell(
                      controller: c,
                      key: ValueKey(c.owner),
                    ),
    );
  }
}
