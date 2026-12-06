import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'g2048.dart';
import 'mathgame.dart';
import 'memory.dart';
import 'simon.dart';
import 'snake.dart';
import 'whack.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: kBg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const App());
}

final List<GameInfo> games = [
  GameInfo(
    id: 'memory',
    title: 'لعبة الذاكرة',
    desc: 'لقا الأزواج المتشابهة',
    emoji: '🧠',
    colors: const [Color(0xFF7C4DFF), Color(0xFF536DFE)],
    builder: () => const MemoryGame(),
  ),
  GameInfo(
    id: '2048',
    title: '2048',
    desc: 'اسحب ودمج الأرقام',
    emoji: '🔢',
    colors: const [Color(0xFF26C6DA), Color(0xFF00ACC1)],
    builder: () => const Game2048(),
  ),
  GameInfo(
    id: 'whack',
    title: 'اضرب الخلد',
    desc: 'كون أسرع من الخلد',
    emoji: '🔨',
    colors: const [Color(0xFFA1887F), Color(0xFF6D4C41)],
    builder: () => const WhackGame(),
  ),
  GameInfo(
    id: 'snake',
    title: 'الثعبان',
    desc: 'كُل وكبّر بلا ما تضرب',
    emoji: '🐍',
    colors: const [Color(0xFF00C853), Color(0xFF00897B)],
    builder: () => const SnakeGame(),
  ),
  GameInfo(
    id: 'simon',
    title: 'سيمون',
    desc: 'احفظ ترتيب الألوان',
    emoji: '🎨',
    colors: const [Color(0xFFFF4081), Color(0xFFE040FB)],
    builder: () => const SimonGame(),
  ),
  GameInfo(
    id: 'math',
    title: 'حساب سريع',
    desc: 'جاوب قبل الوقت',
    emoji: '🧮',
    colors: const [Color(0xFFFF9100), Color(0xFFFF6D00)],
    builder: () => const MathGame(),
  ),
];

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ساحة الألعاب',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF7C4DFF),
        scaffoldBackgroundColor: kBg,
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox()),
      home: const Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with TickerProviderStateMixin {
  late final AnimationController _in =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  late final AnimationController _float =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _in.dispose();
    _float.dispose();
    super.dispose();
  }

  Future<void> _open(GameInfo g) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, __, ___) => g.builder(),
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(c),
            child: child,
          ),
        );
      },
    ));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final total = games.fold<int>(0, (s, g) => s + Store.best(g.id));
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF241B54), kBg],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            AnimatedBuilder(
              animation: _in,
              builder: (_, child) {
                final t = Curves.easeOutCubic.transform(min(1.0, _in.value * 2));
                return Opacity(
                  opacity: t,
                  child: Transform.translate(offset: Offset(0, -24 * (1 - t)), child: child),
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('ساحة الألعاب 🎮',
                          style: TextStyle(
                              color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      const Text('اختار لعبتك وبدا التحدي',
                          style: TextStyle(color: Colors.white60, fontSize: 15)),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0x26FFD740),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text('🏆 $total',
                        style: const TextStyle(
                            color: Color(0xFFFFD740), fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                ]),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.9,
                ),
                itemCount: games.length,
                itemBuilder: (_, i) {
                  final g = games[i];
                  final begin = 0.15 + i * 0.1;
                  return AnimatedBuilder(
                    animation: _in,
                    builder: (_, child) {
                      final raw = ((_in.value - begin) / 0.5).clamp(0.0, 1.0).toDouble();
                      final s = Curves.easeOutBack.transform(raw);
                      return Opacity(
                        opacity: raw,
                        child: Transform.scale(scale: 0.6 + 0.4 * s, child: child),
                      );
                    },
                    child: _GameCard(
                      info: g,
                      best: Store.best(g.id),
                      float: _float,
                      phase: i * 0.7,
                      onTap: () => _open(g),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _GameCard extends StatefulWidget {
  const _GameCard({
    required this.info,
    required this.best,
    required this.float,
    required this.phase,
    required this.onTap,
  });
  final GameInfo info;
  final int best;
  final Animation<double> float;
  final double phase;
  final VoidCallback onTap;
  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final g = widget.info;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: g.colors,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: g.colors.first.withAlpha(90),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Center(
                child: AnimatedBuilder(
                  animation: widget.float,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(0, -7 * sin(widget.float.value * pi + widget.phase)),
                    child: child,
                  ),
                  child: Text(g.emoji, style: const TextStyle(fontSize: 54)),
                ),
              ),
            ),
            Text(g.title,
                style: const TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(g.desc,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0x33000000),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('🏆 ${widget.best}',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
            ),
          ]),
        ),
      ),
    );
  }
}
