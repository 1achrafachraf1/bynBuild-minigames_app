import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kBg = Color(0xFF0F1226);

class Store {
  static SharedPreferences? _p;
  static final Map<String, int> _mem = {};

  static Future<void> init() async {
    try {
      _p = await SharedPreferences.getInstance();
    } catch (_) {}
  }

  static int best(String id) {
    var v = _mem[id] ?? 0;
    try {
      v = max(v, _p?.getInt('best_$id') ?? 0);
    } catch (_) {}
    return v;
  }

  static Future<void> setBest(String id, int v) async {
    _mem[id] = v;
    try {
      await _p?.setInt('best_$id', v);
    } catch (_) {}
  }
}

class GameInfo {
  const GameInfo({
    required this.id,
    required this.title,
    required this.desc,
    required this.emoji,
    required this.colors,
    required this.builder,
  });
  final String id, title, desc, emoji;
  final List<Color> colors;
  final Widget Function() builder;
}

class GameScaffold extends StatelessWidget {
  const GameScaffold({
    super.key,
    required this.title,
    required this.colors,
    required this.score,
    required this.best,
    required this.body,
  });
  final String title;
  final List<Color> colors;
  final int score, best;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(kBg, colors.first, 0.45)!, kBg],
          ),
        ),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(children: [
                Material(
                  color: const Color(0x33FFFFFF),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.arrow_back_rounded, color: Colors.white),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(title,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                ScoreChip(label: 'النقاط', value: score),
                const SizedBox(width: 6),
                ScoreChip(label: '🏆', value: max(best, score)),
              ]),
            ),
            Expanded(child: body),
          ]),
        ),
      ),
    );
  }
}

class ScoreChip extends StatelessWidget {
  const ScoreChip({super.key, required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 56),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (c, a) =>
              ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
          child: Text('$value',
              key: ValueKey(value),
              style: const TextStyle(
                  color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0x26FFFFFF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
      );
}

class IntroCard extends StatelessWidget {
  const IntroCard({
    super.key,
    required this.emoji,
    required this.title,
    required this.text,
    required this.onStart,
  });
  final String emoji, title, text;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0x88000000),
      alignment: Alignment.center,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Transform.scale(
          scale: v,
          child: Opacity(opacity: v.clamp(0.0, 1.0).toDouble(), child: child),
        ),
        child: Container(
          margin: const EdgeInsets.all(28),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1B2040),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(emoji, style: const TextStyle(fontSize: 60)),
            const SizedBox(height: 8),
            Text(title,
                style: const TextStyle(
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.5)),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('ابدأ', style: TextStyle(fontSize: 17)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Saves best score, then shows an animated result dialog.
Future<void> finishGame(
  BuildContext context, {
  required String id,
  required int score,
  required String title,
  required String emoji,
  required VoidCallback onReplay,
}) async {
  final prev = Store.best(id);
  final record = score > prev && score > 0;
  if (record) await Store.setBest(id, score);
  if (!context.mounted) return;
  HapticFeedback.mediumImpact();
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'result',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (ctx, _, __) => _ResultCard(
      gameContext: context,
      title: title,
      emoji: emoji,
      score: score,
      best: max(prev, score),
      record: record,
      onReplay: onReplay,
    ),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
        child: child,
      ),
    ),
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.gameContext,
    required this.title,
    required this.emoji,
    required this.score,
    required this.best,
    required this.record,
    required this.onReplay,
  });
  final BuildContext gameContext;
  final String title, emoji;
  final int score, best;
  final bool record;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Container(
          width: 310,
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A2F66), Color(0xFF171A38)],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0x33FFFFFF)),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30)],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 900),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Text(emoji, style: const TextStyle(fontSize: 58)),
            ),
            const SizedBox(height: 6),
            Text(title,
                style: const TextStyle(
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: score.toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Text('${v.round()}',
                  style: const TextStyle(
                      color: Color(0xFFFFD740), fontSize: 52, fontWeight: FontWeight.w900)),
            ),
            const Text('نقطة', style: TextStyle(color: Colors.white60)),
            const SizedBox(height: 10),
            if (record)
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFD740),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text('🏆 رقم قياسي جديد!',
                      style: TextStyle(
                          color: Color(0xFFFFD740), fontWeight: FontWeight.w800)),
                ),
              )
            else
              Text('أفضل نتيجة: $best', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x55FFFFFF)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    if (gameContext.mounted) Navigator.of(gameContext).pop();
                  },
                  child: const Text('رجوع'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onReplay();
                  },
                  child: const Text('إعادة 🔁'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
