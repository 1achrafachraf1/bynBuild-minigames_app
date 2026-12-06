import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';

class _Hole {
  bool active = false;
  int kind = 1;
  String emoji = '🐹';
  int token = 0;
  String? pop;
  int popId = 0;
  Color popColor = Colors.white;
}

class WhackGame extends StatefulWidget {
  const WhackGame({super.key});
  @override
  State<WhackGame> createState() => _WhackGameState();
}

class _WhackGameState extends State<WhackGame> {
  static const _total = 30;
  final _rnd = Random();
  final _holes = List<_Hole>.generate(9, (_) => _Hole());
  int _score = 0, _left = _total, _best = 0;
  bool _started = false, _running = false;
  Timer? _tick, _spawn;

  @override
  void initState() {
    super.initState();
    _best = Store.best('whack');
  }

  @override
  void dispose() {
    _tick?.cancel();
    _spawn?.cancel();
    super.dispose();
  }

  void _start() {
    _tick?.cancel();
    _spawn?.cancel();
    setState(() {
      for (final h in _holes) {
        h.active = false;
        h.token++;
      }
      _score = 0;
      _left = _total;
      _started = true;
      _running = true;
      _best = Store.best('whack');
    });
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) _end();
    });
    _spawnOne();
  }

  void _spawnOne() {
    if (!mounted || !_running) return;
    final elapsed = _total - _left;
    final empty = [
      for (var i = 0; i < 9; i++)
        if (!_holes[i].active) i
    ];
    if (empty.isNotEmpty) {
      final h = _holes[empty[_rnd.nextInt(empty.length)]];
      final r = _rnd.nextDouble();
      final kind = r < 0.14 ? 3 : (r < 0.24 ? 2 : 1);
      final tok = ++h.token;
      setState(() {
        h.active = true;
        h.kind = kind;
        h.emoji = kind == 1 ? '🐹' : (kind == 2 ? '⭐' : '💣');
      });
      final life = kind == 2 ? 650 : max(520, 1000 - elapsed * 15);
      Timer(Duration(milliseconds: life), () {
        if (mounted && h.active && h.token == tok) setState(() => h.active = false);
      });
    }
    _spawn = Timer(Duration(milliseconds: max(340, 760 - elapsed * 14)), _spawnOne);
  }

  void _hit(int i) {
    if (!_running) return;
    final h = _holes[i];
    if (!h.active) return;
    final d = h.kind == 1 ? 10 : (h.kind == 2 ? 30 : -20);
    d > 0 ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    setState(() {
      h.active = false;
      h.token++;
      h.pop = d > 0 ? '+$d' : '$d';
      h.popColor = d > 0 ? Colors.greenAccent : Colors.redAccent;
      h.popId++;
      _score = max(0, _score + d);
    });
  }

  void _end() {
    if (!_running) return;
    _running = false;
    _tick?.cancel();
    _spawn?.cancel();
    setState(() {
      for (final h in _holes) {
        h.active = false;
      }
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      finishGame(
        context,
        id: 'whack',
        score: _score,
        title: 'سالا الوقت!',
        emoji: '🔨',
        onReplay: _start,
      );
    });
  }

  Widget _hole(int i) {
    final h = _holes[i];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _hit(i),
      child: LayoutBuilder(builder: (_, c) {
        final s = c.biggest.shortestSide;
        return Stack(alignment: Alignment.bottomCenter, clipBehavior: Clip.none, children: [
          Positioned(
            bottom: s * 0.08,
            child: Container(
              width: s * 0.84,
              height: s * 0.3,
              decoration: BoxDecoration(
                color: const Color(0xFF1B0F0A),
                borderRadius: BorderRadius.all(Radius.elliptical(s * 0.42, s * 0.15)),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: s * 0.2,
            height: s * 0.72,
            child: ClipRect(
              child: AnimatedSlide(
                offset: h.active ? Offset.zero : const Offset(0, 1.15),
                duration: const Duration(milliseconds: 170),
                curve: Curves.easeOut,
                child: Center(child: Text(h.emoji, style: TextStyle(fontSize: s * 0.5))),
              ),
            ),
          ),
          Positioned(
            bottom: s * 0.05,
            child: Container(
              width: s * 0.84,
              height: s * 0.15,
              decoration: BoxDecoration(
                color: const Color(0xFF5D4037),
                borderRadius: BorderRadius.all(Radius.elliptical(s * 0.42, s * 0.1)),
              ),
            ),
          ),
          if (h.pop != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(h.popId),
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 700),
                    builder: (_, v, __) => Opacity(
                      opacity: (1 - v).clamp(0.0, 1.0).toDouble(),
                      child: Transform.translate(
                        offset: Offset(0, -26 * v + 10),
                        child: Text(h.pop!,
                            style: TextStyle(
                                color: h.popColor,
                                fontSize: 24,
                                fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'اضرب الخلد',
      colors: const [Color(0xFF8D6E63), Color(0xFF6D4C41)],
      score: _score,
      best: _best,
      body: Stack(children: [
        Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
            child: Row(children: [
              Pill('⏱ $_left'),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    minHeight: 10,
                    value: _left / _total,
                    backgroundColor: const Color(0x26FFFFFF),
                    color: _left > 8 ? const Color(0xFF69F0AE) : const Color(0xFFFF5252),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.count(
                  crossAxisCount: 3,
                  padding: const EdgeInsets.all(16),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [for (var i = 0; i < 9; i++) _hole(i)],
                ),
              ),
            ),
          ),
        ]),
        if (!_started)
          Positioned.fill(
            child: IntroCard(
              emoji: '🔨',
              title: 'اضرب الخلد',
              text: 'اضغط على 🐹 (+10) و ⭐ (+30)\nوحذر من القنابل 💣 (−20)\nعندك 30 ثانية!',
              onStart: _start,
            ),
          ),
      ]),
    );
  }
}
