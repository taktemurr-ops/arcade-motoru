import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:studio_core/app/arcade_stage.dart';
import 'package:studio_core/app/play_kit.dart';
import 'package:studio_core/app/services/audio.dart';
import 'package:studio_core/core/arcade.dart';
import 'package:studio_core/core/level_plan.dart';
import 'package:studio_core/core/missions.dart';
import 'package:studio_core/core/stats.dart';
import '../kit/kit.dart';
import '../texts.dart';
import 'mahalle.dart';
import '../kit/hub_tone.dart';

/// Zemin: 0 asfalt sokak, 1 toprak arsa, 2 parke taşı.
const _ground = [Color(0xFF4A4F57), Color(0xFF9C7A52), Color(0xFF6E6A66)];
const _groundDark = [Color(0xFF3B3F46), Color(0xFF86683F), Color(0xFF5B5753)];

void _stone(Canvas c, Offset o, double r, int k) {
  final col = [const Color(0xFF9EA3A8), const Color(0xFFB8B1A4), const Color(0xFF8C9196)][k % 3];
  c.drawOval(Rect.fromCenter(center: o.translate(3, 5), width: r * 2.2, height: r * 1.7), Paint()..color = Colors.black26);
  c.drawOval(Rect.fromCenter(center: o, width: r * 2.2, height: r * 1.7), Paint()..color = col);
  c.drawOval(Rect.fromCenter(center: o.translate(-r * 0.3, -r * 0.3), width: r * 0.9, height: r * 0.6),
      Paint()..color = Colors.white.withValues(alpha: 0.35));
}

/// Taş kale: iki direk yerine üst üste taşlar; çizgi tebeşirle.
void _goal(Canvas c, double y, bool top) {
  for (final x in [kMfGoalL, kMfGoalR]) {
    for (var k = 0; k < 3; k++) {
      _stone(c, Offset(x + (k == 1 ? 6 : -4), y + (top ? -1 : 1) * (k * 16 - 8)), 18 - k * 2.5, k + (x > 500 ? 1 : 0));
    }
  }
  final chalk = Paint()
    ..color = Colors.white.withValues(alpha: 0.75)
    ..strokeWidth = 5
    ..strokeCap = StrokeCap.round;
  for (var x = kMfGoalL + 24; x < kMfGoalR - 24; x += 26) {
    c.drawLine(Offset(x, y), Offset(x + 14, y), chalk);
  }
}

void _kid(Canvas c, double x, double y, double fx, double fy, Color shirt, bool active, bool kicking, int seed) {
  c.drawOval(Rect.fromCenter(center: Offset(x + 6, y + 10), width: 70, height: 34), Paint()..color = Colors.black26);
  if (active) {
    c.drawCircle(
        Offset(x, y),
        kMfPlayerR + 10,
        Paint()
          ..color = const Color(0xFFFFD60A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5);
  }
  // Ayaklar (baktığı yöne), vururken biri öne uzanır.
  final ang = math.atan2(fy, fx);
  final side = Offset(-math.sin(ang), math.cos(ang));
  final fwd = Offset(math.cos(ang), math.sin(ang));
  final shoe = Paint()..color = const Color(0xFF2B2D42);
  c.drawCircle(Offset(x, y) + side * 14 + fwd * (kicking ? 30 : 16), 9, shoe);
  c.drawCircle(Offset(x, y) - side * 14 + fwd * 8, 9, shoe);
  c.drawCircle(Offset(x, y), kMfPlayerR, Paint()..color = shirt);
  c.drawCircle(
      Offset(x, y),
      kMfPlayerR,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
  final skin = [const Color(0xFFE0AC69), const Color(0xFFC68642), const Color(0xFF8D5524), const Color(0xFFF1C27D)][seed % 4];
  c.drawCircle(Offset(x, y) + fwd * 4, 15, Paint()..color = skin);
  c.drawArc(Rect.fromCircle(center: Offset(x, y) + fwd * 4, radius: 15), ang + math.pi * 0.55, math.pi * 0.9, true,
      Paint()..color = [const Color(0xFF3D2B1F), const Color(0xFF111111), const Color(0xFF6B4226)][seed % 3]);
}

void _ball(Canvas c, double x, double y, double spin) {
  c.drawOval(Rect.fromCenter(center: Offset(x + 4, y + 7), width: 32, height: 16), Paint()..color = Colors.black38);
  c.drawCircle(Offset(x, y), kMfBallR, Paint()..color = Colors.white);
  final dark = Paint()..color = const Color(0xFF222222);
  for (var k = 0; k < 5; k++) {
    final a = spin + k * math.pi * 2 / 5;
    c.drawCircle(Offset(x + math.cos(a) * 9, y + math.sin(a) * 9), 3.6, dark);
  }
  c.drawCircle(Offset(x, y), 4.5, dark);
  c.drawCircle(
      Offset(x, y),
      kMfBallR,
      Paint()
        ..color = Colors.black45
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
}

void paintMahalle(Canvas c, ArcadeSim sim, ArcadePalette p, double t) {
  final s = sim as MahalleSim;
  final lang = arcadeLang;
  final th = s.level.theme;
  // Kaldırımlar ve evlerin önü.
  c.drawRect(const Rect.fromLTWH(0, 0, kWorldW, kWorldH), Paint()..color = hubTone(const Color(0xFFB5A58E), bottom: true));
  final tile = Paint()
    ..color = const Color(0xFF9D8E78)
    ..strokeWidth = 2;
  for (var y = 0.0; y < kWorldH; y += 46) {
    c.drawLine(Offset(0, y), Offset(kMfL - 14, y), tile);
    c.drawLine(Offset(kMfR + 14, y), Offset(kWorldW, y), tile);
  }
  // Duvar dibindeki saksılar ve fener direkleri (süs).
  for (final (x, y) in const [(30.0, 260.0), (970.0, 640.0), (30.0, 1180.0), (970.0, 1380.0)]) {
    c.drawCircle(Offset(x, y), 22, Paint()..color = const Color(0xFFB5523B));
    c.drawCircle(Offset(x, y - 6), 18, Paint()..color = const Color(0xFF4F7942));
  }
  for (final (x, y) in const [(34.0, 760.0), (966.0, 980.0)]) {
    c.drawCircle(Offset(x, y), 9, Paint()..color = const Color(0xFF30343B));
    c.drawCircle(Offset(x, y), 20, Paint()..color = const Color(0xFFFFE8A3).withValues(alpha: 0.35));
  }
  // Saha zemini ve bordür.
  const pitch = Rect.fromLTRB(kMfL, kMfT, kMfR, kMfB);
  c.drawRect(pitch.inflate(14), Paint()..color = const Color(0xFFD9D4CC));
  c.drawRect(pitch, Paint()..color = _ground[th]);
  // Doku: yamalar, çatlaklar ya da parke taşları.
  final dark = Paint()..color = _groundDark[th];
  c.save();
  c.clipRect(pitch);
  if (th == 2) {
    for (var y = kMfT; y < kMfB; y += 40) {
      for (var x = kMfL + ((y ~/ 40) % 2) * 30; x < kMfR; x += 60) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 3, y + 3, 54, 34), const Radius.circular(8)), dark);
      }
    }
    c.drawRect(pitch.deflate(0), Paint()..color = _ground[th].withValues(alpha: 0.45));
  } else {
    final crack = Paint()
      ..color = _groundDark[th]
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    for (final (x, y, w, h) in const [(160.0, 420.0, 120.0, 60.0), (700.0, 300.0, 90.0, 140.0), (260.0, 1100.0, 160.0, 70.0), (760.0, 1240.0, 110.0, 80.0)]) {
      c.drawOval(Rect.fromLTWH(x, y, w, h), dark);
    }
    for (final (x, y) in const [(560.0, 520.0), (330.0, 860.0), (720.0, 960.0)]) {
      c.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + 30, y + 24)
            ..lineTo(x + 18, y + 52)
            ..lineTo(x + 44, y + 80),
          crack);
    }
  }
  c.restore();
  // Tebeşir çizgileri: orta çizgi ve orta yuvarlak (elle çizilmiş gibi).
  final chalk = Paint()
    ..color = Colors.white.withValues(alpha: 0.7)
    ..strokeWidth = 6
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final mid = Path()..moveTo(kMfL + 10, 800);
  for (var x = kMfL + 10; x < kMfR - 10; x += 60) {
    mid.lineTo(x + 60, 800 + math.sin(x / 70) * 4);
  }
  c.drawPath(mid, chalk);
  c.drawOval(Rect.fromCenter(center: const Offset(500, 800), width: 230, height: 214), chalk);
  for (final top in [true, false]) {
    final y = top ? kMfT : kMfB;
    c.drawArc(Rect.fromCenter(center: Offset(500, y), width: 380, height: 300), top ? 0 : math.pi, math.pi, false, chalk);
    _goal(c, y, top);
  }
  // Tebeşirle skor (duvarda).
  paintText(c, '${s.myGoals} - ${s.cpuGoals}', const Offset(500, kMfT - 100), 54, Colors.white.withValues(alpha: 0.85));
  // Oyuncular: önce uzak takım.
  for (var i = s.n - 1; i >= 0; i--) {
    final team = s.teamOf(i);
    final shirt = team == 0 ? p.piece(0) : p.piece(3);
    final active = s.pause == 0 && (i == s.activeA || (i == s.activeB && team == 1 && s.side == 2));
    final kick = team == 0 ? s.ticks - s.kickAt < 10 : s.ticks - s.rivalKickAt < 10;
    _kid(c, s.px[i], s.py[i], s.fx[i], s.fy[i], shirt, active && (team == 0 || s.side == 2), kick && (i == s.activeA || i == s.activeB), i * 7 + s.level.theme);
    if (p.colorBlind) {
      final mark = Paint()
        ..color = Colors.white
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke;
      if (team == 0) {
        c.drawCircle(Offset(s.px[i], s.py[i] + 40), 7, mark);
      } else {
        c.drawRect(Rect.fromCenter(center: Offset(s.px[i], s.py[i] + 40), width: 13, height: 13), mark);
      }
    }
  }
  _ball(c, s.bx, s.by, (s.bx + s.by) / 40);
  if (s.freeze > 30 && s.pause == 0) paintText(c, at(lang, 'kickoff'), const Offset(500, 700), 58, Colors.white);
  if (s.flashTicks > 0) {
    final (String txt, Color col) = switch (s.flash) {
      1 => (at(lang, 'goal'), const Color(0xFFFFD60A)),
      2 => ('${at(lang, 'goal')} ×', const Color(0xFFE63946)),
      3 => (at(lang, 'full_time'), const Color(0xFFFFD60A)),
      4 => (at(lang, 'full_time'), const Color(0xFFE63946)),
      _ => ('', Colors.white),
    };
    if (txt.isNotEmpty) paintText(c, txt, const Offset(500, 620), 84, col);
  }
}

Sfx? mahalleSound(ArcadeSim sim) => switch ((sim as MahalleSim).lastEvent) {
      1 => Sfx.tap,
      2 => Sfx.coin,
      3 => Sfx.error,
      4 => Sfx.combo,
      _ => null,
    };

/// Mahalle Futbolu kuralları: bilgisayara karşı ve çevrimiçi düello.
class MahalleRules extends KitRules {
  MahalleRules(super.gameId)
      : super(
          optionalMechanics: const [],
          gameStats: const [
            GameStat('goals', 'Atılan gol', 'Goals scored', scale: 300),
            GameStat('matches_won', 'Kazanılan maç', 'Matches won', scale: 40),
            GameStat('tackles', 'Top kapma', 'Tackles', scale: 300),
            GameStat('shots', 'Şut', 'Shots', scale: 500),
          ],
          missionTemplates: const [
            MissionTemplate('goals', 'goals', [10, 25, 60]),
            MissionTemplate('matches_won', 'matches_won', [3, 8, 15], coinReward: 80),
            MissionTemplate('tackles', 'tackles', [15, 40, 90]),
          ],
          make: (l) => MahalleSim(MahalleLevel(l.meta, l.d)),
          botFn: mahalleBot,
          ticks: 60 * 60 * 8,
        );

  /// Bilgisayara karşı ve çevrimiçi masa (gerçek zamanlı düello).
  @override
  int get localPlayers => 2;
}

MahalleRules mahalleRules(String id) => MahalleRules(id);

/// Bölüm özeti (test ve görüntüler için).
String mahalleSummary(LevelSpec spec) {
  final l = MahalleLevel(ArcadeMeta.of(spec), spec.difficulty);
  return '${l.side}v${l.side} → ${l.goalsToWin}';
}
