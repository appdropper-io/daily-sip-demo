import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'water_log.dart';

const violet = Color(0xFF7C3AED);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(DailySipApp(log: WaterLog(prefs)));
}

class DailySipApp extends StatelessWidget {
  const DailySipApp({super.key, required this.log});

  final WaterLog log;

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: violet,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Daily Sip',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: HomeScreen(log: log),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.log});

  final WaterLog log;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late int _glasses = widget.log.today;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnight();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    super.dispose();
  }

  // Timers don't run reliably in the background, so re-check on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    setState(() => _glasses = widget.log.today);
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    _midnight = Timer(widget.log.untilMidnight, _refresh);
  }

  void _addGlass() {
    final count = widget.log.addGlass();
    setState(() => _glasses = count);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final left = dailyGoal - _glasses;
    final message = left <= 0
        ? 'Goal reached. Nice work!'
        : '$left ${left == 1 ? 'glass' : 'glasses'} to go';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'Daily Sip',
                style: text.headlineSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: _Ring(glasses: _glasses),
                    ),
                  ),
                ),
              ),
              Text(message, style: text.titleMedium),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _addGlass,
                icon: const Icon(Icons.water_drop),
                label: const Text('Add a glass'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(260, 60),
                  textStyle: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.glasses});

  final int glasses;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return TweenAnimationBuilder<double>(
      tween: Tween(end: math.min(glasses / dailyGoal, 1)),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => CustomPaint(
        painter: RingPainter(
          progress: progress,
          track: colors.primary.withValues(alpha: 0.15),
          fill: colors.primary,
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.all(56),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$glasses',
                style: text.displayLarge?.copyWith(
                  fontSize: 96,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: colors.primary,
                ),
              ),
              Text(
                'of $dailyGoal glasses',
                style: text.titleMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RingPainter extends CustomPainter {
  const RingPainter({
    required this.progress,
    required this.track,
    required this.fill,
  });

  /// From 0 (empty) to 1 (full).
  final double progress;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.1;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(RingPainter old) =>
      old.progress != progress || old.track != track || old.fill != fill;
}
