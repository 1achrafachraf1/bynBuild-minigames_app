import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';

class _Tile {
  _Tile(this.id, this.v, this.r, this.c, this.from);
  final int id;
  int v, r, c;
  double from;
  bool dead = false;
}

class Game2048 extends StatefulWidget {
  const Game2048({super.key});
  @override
  State<Game2048> createState() => _Game2048State();
}

class _Game2048State extends State<Game2048> {
  static const _pal = [
    Color(0xFF4FC3F7), Color(0xFF29B6F6), Color(0xFF26C6DA), Color(0xFF26A69A),
    Color(0xFF66BB6A), Color(0xFF9CCC65), Color(0xFFFFCA28), Color(0xFFFFA726),
    Color(0xFFFF7043), Color(0xFFEC407A), Color(0xFFAB47BC),
  ];
  final _rnd = Random();
  List<_Tile> _tiles = [];
  int _id = 0, _score = 0, _best = 0;
  bool _over = false;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _tiles = [];
    _score = 0;
    _over = false;
    _best = Store.best('2048');
    _add();
    _add();
  }

  void _add() {
    final occ = <int>{
      for (final t in _tiles)
        if (!t.dead) t.r * 4 + t.c
    };
    final free = [
      for (var i = 0; i < 16; i++)
        if (!occ.contains(i)) i
    ];
    if (free.isEmpty) return;
    final p = free[_rnd.nextInt(free.length)];
    _tiles.add(_Tile(_id++, _rnd.nextDouble() < 0.9 ? 2 : 4, p ~/ 4, p % 4, 0.0));
  }

  bool _canMove() {
    final g = List.generate(4, (_) => List<int>.filled(4, 0));
    for (final t in _tiles) {
      if (!t.dead) g[t.r][t.c] = t.v;
    }
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        if (g[r][c] == 0) return true;
        if (c < 3 && g[r][c] == g[r][c + 1]) return true;
        if (r < 3 && g[r][c] == g[r + 1][c]) return true;
      }
    }
    return false;
  }

  void _move(int dr, int dc) {
    if (_over) return;
    _tiles.removeWhere((t) => t.dead);
    final g = List.generate(4, (_) => List<_Tile?>.filled(4, null));
    for (final t in _tiles) {
      g[t.r][t.c] = t;
    }
    var moved = false;
    var gain = 0;
    for (var i = 0; i < 4; i++) {
      final line = <_Tile>[];
      for (var j = 0; j < 4; j++) {
        final r = dr == 0 ? i : (dr < 0 ? j : 3 - j);
        final c = dc == 0 ? i : (dc < 0 ? j : 3 - j);
        final t = g[r][c];
        if (t != null) line.add(t);
      }
      var pos = 0, k = 0;
      while (k < line.length) {
        final t = line[k];
        final nr = dr == 0 ? i : (dr < 0 ? pos : 3 - pos);
        final nc = dc == 0 ? i : (dc < 0 ? pos : 3 - pos);
        if (t.r != nr || t.c != nc) moved = true;
        t.r = nr;
        t.c = nc;
        if (k + 1 < line.length && line[k + 1].v == t.v) {
          final o = line[k + 1];
          o.r = nr;
          o.c = nc;
          o.dead = true;
          t.v *= 2;
          t.from = 1.3;
          gain += t.v;
          moved = true;
          k += 2;
        } else {
          k++;
        }
        pos++;
      }
    }
    if (!moved) return;
    _add();
    HapticFeedback.selectionClick();
    final won = _tiles.any((t) => !t.dead && t.v >= 2048);
    final lost = !won && !_canMove();
    setState(() {
      _score += gain;
      if (_score > _best) _best = _score;
      if (won || lost) _over = true;
    });
    Timer(const Duration(milliseconds: 170), () {
      if (mounted) setState(() => _tiles.removeWhere((t) => t.dead));
    });
    if (won || lost) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        finishGame(
          context,
          id: '2048',
          score: _score,
          title: won ? 'وصلتي 2048! 🎉' : 'ما بقات حركات',
          emoji: won ? '👑' : '🧩',
          onReplay: () => setState(_reset),
        );
      });
    }
  }

  void _onPan(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond;
    if (v.distance < 150) return;
    if (v.dx.abs() > v.dy.abs()) {
      _move(0, v.dx > 0 ? 1 : -1);
    } else {
      _move(v.dy > 0 ? 1 : -1, 0);
    }
  }

  Color _color(int v) {
    var i = 0, x = v;
    while (x > 2) {
      x ~/= 2;
      i++;
    }
    return i < _pal.length ? _pal[i] : const Color(0xFF7E57C2);
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: '2048',
      colors: const [Color(0xFF26C6DA), Color(0xFF00ACC1)],
      score: _score,
      best: _best,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanEnd: _onPan,
        child: LayoutBuilder(builder: (_, c) {
          final side = max(120.0, min(c.maxWidth, c.maxHeight) - 24);
          final gap = side * 0.03;
          final cell = (side - gap * 5) / 4;
          final live = [..._tiles]..sort((a, b) => (a.dead ? 0 : 1) - (b.dead ? 0 : 1));
          return Center(
            child: Container(
              width: side,
              height: side,
              decoration: BoxDecoration(
                color: const Color(0xFF1C2244),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(children: [
                for (var i = 0; i < 16; i++)
                  Positioned(
                    left: gap + (i % 4) * (cell + gap),
                    top: gap + (i ~/ 4) * (cell + gap),
                    width: cell,
                    height: cell,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF262D58),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                for (final t in live)
                  AnimatedPositioned(
                    key: ValueKey(t.id),
                    duration: const Duration(milliseconds: 150),
                    curve: Curves.easeOutCubic,
                    left: gap + t.c * (cell + gap),
                    top: gap + t.r * (cell + gap),
                    width: cell,
                    height: cell,
                    child: _TileBox(
                      key: ValueKey('${t.id}_${t.v}'),
                      v: t.v,
                      from: t.from,
                      color: _color(t.v),
                    ),
                  ),
              ]),
            ),
          );
        }),
      ),
    );
  }
}

class _TileBox extends StatelessWidget {
  const _TileBox({super.key, required this.v, required this.from, required this.color});
  final int v;
  final double from;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: from, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: color.withAlpha(90), blurRadius: 8)],
        ),
        child: Center(
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text('$v',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
            ),
          ),
        ),
      ),
    );
  }
}
