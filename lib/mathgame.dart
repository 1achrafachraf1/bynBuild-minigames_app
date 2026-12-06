import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';

class _Q {
  _Q(this.text, this.ans, this.opts);
  final String text;
  final int ans;
  final List<int> opts;
}

class MathGame extends StatefulWidget {
  const MathGame({super.key});
  @override
  State<MathGame> createState() => _MathGameState();
}

class _MathGameState extends State<MathGame> with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final AnimationController _ctl = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _answer(-1);
    });
  _Q _q = _Q('', 0, [0, 0, 0, 0]);
  int _qid = 0, _score = 0, _best = 0, _lives = 3, _streak = 0, _picked = -2;
  bool _started = false, _locked = true;

  @override
  void initState() {
    super.initState();
    _best = Store.best('math');
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  _Q _gen() {
    final lvl = min(_score ~/ 60, 6);
    final op = _rnd.nextInt(lvl == 0 ? 2 : 3);
    int a, b, ans;
    String sym;
    if (op == 0) {
      a = _rnd.nextInt(10 + lvl * 10) + 2;
      b = _rnd.nextInt(10 + lvl * 10) + 2;
      ans = a + b;
      sym = '+';
    } else if (op == 1) {
      a = _rnd.nextInt(20 + lvl * 15) + 5;
      b = _rnd.nextInt(a) + 1;
      ans = a - b;
      sym = '−';
    } else {
      a = _rnd.nextInt(8 + lvl) + 2;
      b = _rnd.nextInt(8 + lvl) + 2;
      ans = a * b;
      sym = '×';
    }
    final opts = <int>{ans};
    while (opts.length < 4) {
      var d = _rnd.nextInt(10) + 1;
      if (_rnd.nextBool()) d = -d;
      if (ans + d >= 0) opts.add(ans + d);
    }
    return _Q('$a $sym $b', ans, opts.toList()..shuffle(_rnd));
  }

  void _start() {
    setState(() {
      _score = 0;
      _lives = 3;
      _streak = 0;
      _started = true;
      _best = Store.best('math');
    });
    _next();
  }

  void _next() {
    final lvl = min(_score ~/ 60, 6);
    setState(() {
      _q = _gen();
      _qid++;
      _picked = -2;
      _locked = false;
    });
    _ctl.duration = Duration(milliseconds: max(3000, 7000 - lvl * 600));
    _ctl.forward(from: 0);
  }

  void _answer(int idx) {
    if (_locked || !_started) return;
    _locked = true;
    _ctl.stop();
    final ok = idx >= 0 && _q.opts[idx] == _q.ans;
    setState(() {
      _picked = idx;
      if (ok) {
        _streak++;
        _score += 10 + min(_streak, 5) * 2;
      } else {
        _lives--;
        _streak = 0;
      }
    });
    ok ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      if (_lives <= 0) {
        finishGame(
          context,
          id: 'math',
          score: _score,
          title: 'سالات الأرواح',
          emoji: '🧮',
          onReplay: _start,
        );
      } else {
        _next();
      }
    });
  }

  Color _optColor(int i) {
    if (_picked == -2) return const Color(0xFF2B3266);
    if (_q.opts[i] == _q.ans) return const Color(0xFF2E9E5B);
    if (i == _picked) return const Color(0xFFD32F2F);
    return const Color(0xFF2B3266);
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'حساب سريع',
      colors: const [Color(0xFFFF9100), Color(0xFFFF6D00)],
      score: _score,
      best: _best,
      body: Stack(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(children: [
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                for (var i = 0; i < 3; i++)
                  AnimatedScale(
                    scale: _lives > i ? 1.0 : 0.6,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    child: Text(_lives > i ? '❤️' : '🖤', style: const TextStyle(fontSize: 26)),
                  ),
              ]),
              AnimatedOpacity(
                opacity: _streak >= 2 ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: Pill('🔥 x$_streak'),
              ),
            ]),
            const SizedBox(height: 14),
            AnimatedBuilder(
              animation: _ctl,
              builder: (_, __) => ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  minHeight: 10,
                  value: 1 - _ctl.value,
                  backgroundColor: const Color(0x26FFFFFF),
                  color: _ctl.value < 0.65 ? const Color(0xFFFFB74D) : const Color(0xFFFF5252),
                ),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              height: 90,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0.4, 0), end: Offset.zero).animate(a),
                    child: c,
                  ),
                ),
                child: Directionality(
                  key: ValueKey(_qid),
                  textDirection: TextDirection.ltr,
                  child: Center(
                    child: Text(_q.text.isEmpty ? '' : '${_q.text} = ?',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 46, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.7,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < 4; i++)
                    GestureDetector(
                      onTap: () => _answer(i),
                      child: AnimatedScale(
                        scale: _picked == i ? 0.94 : 1.0,
                        duration: const Duration(milliseconds: 150),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          decoration: BoxDecoration(
                            color: _optColor(i),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0x33FFFFFF)),
                          ),
                          alignment: Alignment.center,
                          child: Text('${_q.opts[i]}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ]),
        ),
        if (!_started)
          Positioned.fill(
            child: IntroCard(
              emoji: '🧮',
              title: 'حساب سريع',
              text: 'جاوب قبل ما يسالي الوقت!\nعندك 3 أرواح ❤️\nكل جواب صحيح متتالي يعطيك بونوس 🔥',
              onStart: _start,
            ),
          ),
      ]),
    );
  }
}
