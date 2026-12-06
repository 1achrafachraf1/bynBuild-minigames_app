import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';

class SimonGame extends StatefulWidget {
  const SimonGame({super.key});
  @override
  State<SimonGame> createState() => _SimonGameState();
}

class _SimonGameState extends State<SimonGame> {
  static const _cols = [
    Color(0xFFFF5252),
    Color(0xFF448AFF),
    Color(0xFF69F0AE),
    Color(0xFFFFD740),
  ];
  final _rnd = Random();
  List<int> _seq = [];
  int _lit = -1, _idx = 0, _score = 0, _best = 0, _gen = 0;
  bool _input = false, _over = false;
  String _status = 'جاهز؟';

  @override
  void initState() {
    super.initState();
    _best = Store.best('simon');
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _newGame();
    });
  }

  @override
  void dispose() {
    _gen++;
    super.dispose();
  }

  void _newGame() {
    _gen++;
    setState(() {
      _seq = [_rnd.nextInt(4)];
      _score = 0;
      _idx = 0;
      _over = false;
      _input = false;
      _lit = -1;
      _best = Store.best('simon');
    });
    _play();
  }

  Future<void> _play() async {
    final g = _gen;
    setState(() {
      _input = false;
      _status = 'شوف الترتيب 👀';
    });
    await Future.delayed(const Duration(milliseconds: 700));
    final on = max(200, 480 - _seq.length * 16);
    for (final p in _seq) {
      if (!mounted || g != _gen) return;
      setState(() => _lit = p);
      HapticFeedback.selectionClick();
      await Future.delayed(Duration(milliseconds: on));
      if (!mounted || g != _gen) return;
      setState(() => _lit = -1);
      await Future.delayed(const Duration(milliseconds: 170));
    }
    if (!mounted || g != _gen) return;
    setState(() {
      _input = true;
      _idx = 0;
      _status = 'دورك! 👆';
    });
  }

  Future<void> _tap(int i) async {
    if (!_input || _over) return;
    final g = _gen;
    HapticFeedback.lightImpact();
    setState(() => _lit = i);
    Future.delayed(const Duration(milliseconds: 160), () {
      if (mounted && g == _gen && _lit == i) setState(() => _lit = -1);
    });
    if (_seq[_idx] != i) {
      _over = true;
      _input = false;
      HapticFeedback.heavyImpact();
      setState(() => _status = 'غلطتي! 😬');
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted || g != _gen) return;
      finishGame(
        context,
        id: 'simon',
        score: _score,
        title: 'غلطتي في الترتيب',
        emoji: '🎨',
        onReplay: _newGame,
      );
      return;
    }
    _idx++;
    if (_idx == _seq.length) {
      _input = false;
      setState(() {
        _score = _seq.length;
        _status = 'ممتاز! ✨';
      });
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted || g != _gen) return;
      _seq.add(_rnd.nextInt(4));
      _play();
    }
  }

  Widget _pad(int i) {
    final on = _lit == i;
    final bright = _cols[i];
    final dim = Color.lerp(bright, kBg, 0.6)!;
    return GestureDetector(
      onTapDown: (_) => _tap(i),
      child: AnimatedScale(
        scale: on ? 1.04 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: on ? bright : dim,
            borderRadius: BorderRadius.circular(30),
            boxShadow: on
                ? [BoxShadow(color: bright.withAlpha(200), blurRadius: 34, spreadRadius: 3)]
                : const [],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'سيمون',
      colors: const [Color(0xFFFF4081), Color(0xFFE040FB)],
      score: _score,
      best: _best,
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(scale: a, child: c),
            ),
            child: Text(_status,
                key: ValueKey(_status),
                style: const TextStyle(
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          ),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Stack(alignment: Alignment.center, children: [
                  GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [for (var i = 0; i < 4; i++) _pad(i)],
                  ),
                  IgnorePointer(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: kBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0x44FFFFFF), width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Text('${_seq.length}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 18),
          child: Text('كرّر الترتيب بنفس الألوان', style: TextStyle(color: Colors.white54)),
        ),
      ]),
    );
  }
}
