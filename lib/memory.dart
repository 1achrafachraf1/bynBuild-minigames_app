import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';

class MemoryGame extends StatefulWidget {
  const MemoryGame({super.key});
  @override
  State<MemoryGame> createState() => _MemoryGameState();
}

class _MemoryGameState extends State<MemoryGame> {
  static const _all = ['🍕', '🚀', '🐱', '⚽', '🎸', '🌈', '🍉', '👑', '🦄', '🎲', '🍩', '🐼'];
  final _rnd = Random();
  List<String> _faces = [];
  List<int> _cards = [];
  List<bool> _up = [], _done = [];
  int? _first;
  bool _lock = false, _started = false;
  int _moves = 0, _secs = 0, _pairs = 0, _bonus = 0, _best = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _best = Store.best('memory');
    _reset();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _reset() {
    _timer?.cancel();
    final pool = List<String>.from(_all)..shuffle(_rnd);
    _faces = pool.take(8).toList();
    _cards = [
      for (var i = 0; i < 8; i++) ...[i, i]
    ]..shuffle(_rnd);
    _up = List<bool>.filled(16, false);
    _done = List<bool>.filled(16, false);
    _first = null;
    _lock = false;
    _started = false;
    _moves = 0;
    _secs = 0;
    _pairs = 0;
    _bonus = 0;
    _best = Store.best('memory');
  }

  void _tap(int i) {
    if (_lock || _up[i] || _done[i]) return;
    if (!_started) {
      _started = true;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _secs++);
      });
    }
    HapticFeedback.selectionClick();
    setState(() => _up[i] = true);
    final f = _first;
    if (f == null) {
      _first = i;
      return;
    }
    _first = null;
    _lock = true;
    setState(() => _moves++);
    if (_cards[f] == _cards[i]) {
      Future.delayed(const Duration(milliseconds: 380), () {
        if (!mounted) return;
        HapticFeedback.lightImpact();
        setState(() {
          _done[f] = true;
          _done[i] = true;
          _pairs++;
          _lock = false;
        });
        if (_pairs == 8) _win();
      });
    } else {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() {
          _up[f] = false;
          _up[i] = false;
          _lock = false;
        });
      });
    }
  }

  void _win() {
    _timer?.cancel();
    final b = max(0, 600 - (_moves - 8) * 25 - _secs * 3);
    setState(() => _bonus = b);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      finishGame(
        context,
        id: 'memory',
        score: _pairs * 100 + _bonus,
        title: 'برافو! كملتي اللعبة',
        emoji: '🧠',
        onReplay: () => setState(_reset),
      );
    });
  }

  String get _time =>
      '${(_secs ~/ 60).toString().padLeft(2, '0')}:${(_secs % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'لعبة الذاكرة',
      colors: const [Color(0xFF7C4DFF), Color(0xFF536DFE)],
      score: _pairs * 100 + _bonus,
      best: _best,
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Pill('🎯 الحركات: $_moves'),
            const SizedBox(width: 10),
            Pill('⏱ $_time'),
          ]),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                padding: const EdgeInsets.all(14),
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 16,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 9,
                  crossAxisSpacing: 9,
                ),
                itemBuilder: (_, i) => _MemCard(
                  face: _faces[_cards[i]],
                  show: _up[i] || _done[i],
                  done: _done[i],
                  onTap: () => _tap(i),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _MemCard extends StatelessWidget {
  const _MemCard({
    required this.face,
    required this.show,
    required this.done,
    required this.onTap,
  });
  final String face;
  final bool show, done;
  final VoidCallback onTap;

  Widget _front() => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: done ? const Color(0xFF2E9E5B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: done
              ? const [BoxShadow(color: Color(0x8869F0AE), blurRadius: 14)]
              : const [],
        ),
        child: Center(
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text(face, style: const TextStyle(fontSize: 40)),
            ),
          ),
        ),
      );

  Widget _back() => Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        child: const Center(
          child: Text('?',
              style: TextStyle(
                  color: Color(0xAAFFFFFF), fontSize: 30, fontWeight: FontWeight.w900)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: show ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
        builder: (_, v, __) {
          final front = v >= 0.5;
          final child = front
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(pi),
                  child: _front(),
                )
              : _back();
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(pi * v),
            child: child,
          );
        },
      ),
    );
  }
}
