// Mortmure: hold the wall against the horde.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio/sound.dart';
import 'meta/notifications.dart';
import 'meta/profile.dart';
import 'ui/screens.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: kBg,
    ),
  );
  final profile = Profile();
  await profile.load();
  await Sound.i.init(profile);
  // Fire and forget: notifications must never delay or block startup.
  // rescheduleForProfile initializes the plugin, and MapScreen picks up a
  // pending deep link whenever it becomes available.
  unawaited(NotificationService.i.rescheduleForProfile(profile));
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
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(Sound.i.pauseMusic());
    }
    // Stamp only on a real backgrounding: coming back from paused passes
    // through hidden again, and stamping there would erase offline time.
    if (state == AppLifecycleState.paused) {
      widget.profile.stampSeen();
      unawaited(NotificationService.i.rescheduleForProfile(widget.profile));
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(Sound.i.resumeMusic());
      unawaited(NotificationService.i.rescheduleForProfile(widget.profile));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mortmure',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPurple,
          brightness: Brightness.dark,
          surface: kPanel,
        ),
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

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;
  bool _done = false;
  bool _introFinished = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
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
    if (_done) {
      if (!widget.profile.introSeen && !_introFinished) {
        return IntroScreen(
          onDone: () {
            widget.profile.introSeen = true;
            widget.profile.save();
            setState(() => _introFinished = true);
          },
        );
      }
      return MapScreen(profile: widget.profile);
    }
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
                  scale: Tween<double>(begin: 0.8, end: 1).animate(
                    CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
                  ),
                  child: Text(
                    'MORTMURE',
                    style: TextStyle(
                      fontFamily: 'Luckiest',
                      color: Colors.white,
                      fontSize: 42,
                      letterSpacing: 6,
                      shadows: [
                        Shadow(
                          color: kRed.withValues(alpha: 0.8),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'HOLD THE LINE. FEED THE WALL.',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final PageController _pages = PageController();
  int _page = 0;

  static const _content = [
    (
      Icons.shield,
      'THE WALL IS ALL THAT IS LEFT',
      'The dead climb out of the fog. You hold the wall, and everything behind it.',
    ),
    (
      Icons.gps_fixed,
      'SLIDE TO AIM',
      'Your gun fires by itself. Slide your thumb to stand under the target.',
    ),
    (
      Icons.trending_up,
      'UPGRADE, THEN PUSH',
      'Coins buy a stronger gun, a tougher wall and a faster turret. Then go deeper.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = _content[_page];
    return Scaffold(
      backgroundColor: const Color(0xFF05050F),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: widget.onDone,
                  child: const Text(
                    'SKIP',
                    style: TextStyle(
                      color: Colors.white38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Icon(icon, size: 90, color: kRed),
              const SizedBox(height: 28),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _content.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _page ? kRed : Colors.white24,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kRed,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (_page == _content.length - 1) {
                      widget.onDone();
                    } else {
                      setState(() => _page++);
                    }
                  },
                  child: Text(
                    _page == _content.length - 1 ? 'HOLD THE WALL' : 'NEXT',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
