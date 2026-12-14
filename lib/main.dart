// Mortmure: hold the wall against the horde.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio/sound.dart';
import 'meta/profile.dart';
import 'ui/screens.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: kBg,
  ));
  final profile = Profile();
  await profile.load();
  await Sound.i.init(profile);
  runApp(MortmureApp(profile: profile));
}

class MortmureApp extends StatefulWidget {
  const MortmureApp({super.key, required this.profile});
  final Profile profile;

  @override
  State<MortmureApp> createState() => _MortmureAppState();
}

class _MortmureAppState extends State<MortmureApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) widget.profile.stampSeen();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mortmure',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kPurple, brightness: Brightness.dark, surface: kPanel),
        scaffoldBackgroundColor: kBg,
        fontFamily: 'Roboto',
      ),
      home: SplashGate(profile: widget.profile),
    );
  }
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.profile});
  final Profile profile;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _timer = Timer(const Duration(milliseconds: 1900), () {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return MapScreen(profile: widget.profile);
    return Scaffold(
      backgroundColor: const Color(0xFF05050F),
      body: GestureDetector(
        onTap: () => setState(() => _done = true),
        child: Center(
          child: FadeTransition(
            opacity: _c,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: Tween<double>(begin: 0.8, end: 1).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
                  child: Text(
                    'MORTMURE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                      shadows: [Shadow(color: kRed.withValues(alpha: 0.8), blurRadius: 24)],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'HOLD THE LINE. FEED THE WALL.',
                  style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
