import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';

const _cols = 16;
const _rows = 22;

class SnakeGame extends StatefulWidget {
  const SnakeGame({super.key});
  @override
  State<SnakeGame> createState() => _SnakeGameState();
}

class _SnakeGameState extends State<SnakeGame> with SingleTickerProviderStateMixin {
  final _rnd = Random();
  List<Point<int>> _snake = [];
  Point<int> _dir = const Point(1, 0);
  Point<int> _next = const Point(1, 0);
  Point<int> _food = const Point(0, 0);
  Timer? _t;
  int _score = 0, _best = 0;
  bool _started = false, _dead = false;
  Offset _acc = Offset.zero;
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void dispose() {
    _t?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  void _reset() {
    _t?.cancel();
    _snake = [const Point(6, 11), const Point(5, 11), const Point(4, 11)];
    _dir = const Point(1, 0);
    _next = const Point(1, 0);
    _score = 0;
    _dead = false;
    _best = Store.best('snake');
    _spawnFood();
  }

  void _spawnFood() {
    Point<int> p;
    do {
      p = Point(_rnd.nextInt(_cols), _rnd.nextInt(_rows));
    } while (_snake.contains(p));
    _food = p;
  }

  void _start() {
    setState(() {
      _reset();
      _started = true;
    });
    _schedule();
  }

  void _schedule() {
    _t?.cancel();
    final ms = max(70, 160 - (_snake.length - 3) * 4);
    _t = Timer(Duration(milliseconds: ms), _step);
  }

  void _step() {
    if (!mounted || _dead) return;
    _dir = _next;
    final head = _snake.first + _dir;
    final eating = head == _food;
    final body = eating ? _snake : _snake.sublist(0, _snake.length - 1);
    if (head.x < 0 || head.y < 0 || head.x >= _cols || head.y >= _rows || body.contains(head)) {
      _die();
      return;
    }
    setState(() {
      _snake.insert(0, head);
      if (eating) {
        _score += 10;
        _spawnFood();
        HapticFeedback.lightImpact();
      } else {
        _snake.removeLast();
      }
    });
    _schedule();
  }

  void _die() {
    _dead = true;
    _t?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {});
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      finishGame(
        context,
        id: 'snake',
        score: _score,
        title: 'خسرتي!',
        emoji: '🐍',
        onReplay: _start,
      );
    });
  }

  void _turn(Point<int> d) {
    if (d.x + _dir.x == 0 && d.y + _dir.y == 0) return;
    _next = d;
  }

  void _onPan(DragUpdateDetails d) {
    _acc += d.delta;
    if (_acc.distance < 14) return;
    if (_acc.dx.abs() > _acc.dy.abs()) {
      _turn(Point(_acc.dx > 0 ? 1 : -1, 0));
    } else {
      _turn(Point(0, _acc.dy > 0 ? 1 : -1));
    }
    _acc = Offset.zero;
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'الثعبان',
      colors: const [Color(0xFF00C853), Color(0xFF00897B)],
      score: _score,
      best: _best,
      body: Stack(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) => _acc = Offset.zero,
          onPanUpdate: _onPan,
          child: LayoutBuilder(builder: (_, c) {
            final cell = max(8.0, min((c.maxWidth - 24) / _cols, (c.maxHeight - 16) / _rows));
            return Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0x44FFFFFF), width: 2),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: CustomPaint(
                    size: Size(cell * _cols, cell * _rows),
                    painter: _SnakePainter(List<Point<int>>.of(_snake), _food, _pulse, cell, _dead),
                  ),
                ),
              ),
            );
          }),
        ),
        if (!_started)
          Positioned.fill(
            child: IntroCard(
              emoji: '🐍',
              title: 'الثعبان',
              text: 'اسحب بصباعك لتغيير الاتجاه\nكُل التفاح 🍎 وكبّر الثعبان\nما تضرب الحيط ولا جسمك!',
              onStart: _start,
            ),
          ),
      ]),
    );
  }
}

class _SnakePainter extends CustomPainter {
  _SnakePainter(this.snake, this.food, this.pulse, this.cell, this.dead)
      : super(repaint: pulse);
  final List<Point<int>> snake;
  final Point<int> food;
  final Animation<double> pulse;
  final double cell;
  final bool dead;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF12172E));
    final cp = Paint()..color = const Color(0x0DFFFFFF);
    for (var x = 0; x < _cols; x++) {
      for (var y = 0; y < _rows; y++) {
        if ((x + y).isEven) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), cp);
        }
      }
    }
    // food
    final fc = Offset((food.x + 0.5) * cell, (food.y + 0.5) * cell);
    final fr = cell * (0.32 + 0.07 * pulse.value);
    canvas.drawCircle(
        fc,
        fr * 1.5,
        Paint()
          ..color = const Color(0x88FF5252)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.4));
    canvas.drawCircle(fc, fr, Paint()..color = const Color(0xFFFF5252));
    canvas.drawCircle(fc.translate(-fr * 0.3, -fr * 0.3), fr * 0.25,
        Paint()..color = const Color(0xAAFFFFFF));
    // snake
    final n = snake.length;
    for (var i = n - 1; i >= 0; i--) {
      final p = snake[i];
      final t = n <= 1 ? 0.0 : i / (n - 1);
      var col = Color.lerp(const Color(0xFF69F0AE), const Color(0xFF00897B), t)!;
      if (dead) col = Color.lerp(col, Colors.grey, 0.6)!;
      final inset = cell * (i == 0 ? 0.04 : 0.08);
      final rect = Rect.fromLTWH(p.x * cell + inset, p.y * cell + inset,
          cell - inset * 2, cell - inset * 2);
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.32)), Paint()..color = col);
    }
    if (n >= 2) {
      final h = snake[0];
      final d = h - snake[1];
      final c = Offset((h.x + 0.5) * cell, (h.y + 0.5) * cell);
      final fwd = Offset(d.x.toDouble(), d.y.toDouble()) * (cell * 0.12);
      final perp = Offset(-d.y.toDouble(), d.x.toDouble()) * (cell * 0.2);
      for (final s in [1.0, -1.0]) {
        final e = c + fwd + perp * s;
        canvas.drawCircle(e, cell * 0.14, Paint()..color = Colors.white);
        canvas.drawCircle(e + fwd * 0.5, cell * 0.07, Paint()..color = Colors.black87);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnakePainter old) => true;
}
