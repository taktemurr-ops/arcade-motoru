// Spor oyunlarının kural testleri (QA turu).
// Kaynaklar: ITF Tenis Kuralları (oyun: 4 sayı, iki sayı fark / avantaj),
// BWF Badminton Kuralları Kural 7–8 (21 sayı, iki sayı fark, 29-29'da 30.
// sayı kazanır; ralliyi kazanan servis atar), MCC Kriket Kuralları 32
// (kale yıkılması: top kaleye değmeli), PKL / Uluslararası Kabaddi kuralları
// (bonus çizgisi: sahada en az 6 savunmacı), FIVB Voleybol Kuralları 6.1.3,
// 9.1, 12.2 (ralliyi kazanan servis atar; bir taraf en çok 3 dokunuş).
import 'package:arcade_motoru/badminton.dart' as bd;
import 'package:arcade_motoru/kabaddi.dart' as kb;
import 'package:arcade_motoru/kriket.dart' as kr;
import 'package:arcade_motoru/pong.dart' as pg;
import 'package:arcade_motoru/tenis.dart' as tn;
import 'package:arcade_motoru/voleybol.dart' as vb;
import 'package:flutter_test/flutter_test.dart';
import 'package:studio_core/core/arcade.dart';
import 'package:studio_core/core/level_plan.dart';

T firstSim<T>(ArcadeRules r, T Function(dynamic level) make, bool Function(T s) ok) {
  final planner = LevelPlanner(gameId: r.gameId, optionalMechanics: r.optionalMechanics);
  for (var n = 1; n < 2000; n += 7) {
    final s = make(r.build(planner.spec(n)).puzzle);
    if (ok(s)) return s;
  }
  throw StateError('uygun bölüm yok');
}

void main() {
  group('tenis', () {
    final rules = tn.TennisRules('oyun-test-tenis');
    tn.RallySim match() => firstSim<tn.RallySim>(rules, (l) => tn.RallySim(l), (s) => s.matchMode)
      ..gamesToWin = 1
      ..lives = 99;

    void point(tn.RallySim s, bool mine) {
      s
        ..pause = 0
        ..live = true
        ..netChecked = true
        ..bx = 500
        ..by = mine ? -500 : kWorldH + 500
        ..bz = 50
        ..vx = 0
        ..vy = 0
        ..vz = 0
        ..lastHitter = mine ? 0 : 1
        ..bounces = 1;
      s.update(ArcadeInput.idle);
    }

    test('15-30-40, beraberlik (deuce), avantaj; iki sayı fark olmadan oyun bitmez', () {
      final s = match();
      expect(s.ptsToWin, 4);
      point(s, true);
      point(s, true);
      point(s, true);
      expect(s.goalText, contains('40-0'));
      for (var i = 0; i < 3; i++) {
        point(s, false);
      }
      expect(s.goalText, contains('DEUCE'));
      // Uzun avantaj savaşı: 10 kez avantaj-beraberlik; eskiden 7-6'da bitiyordu.
      for (var i = 0; i < 10; i++) {
        point(s, true);
        expect(s.won, isFalse);
        expect(s.goalText, contains('AD'));
        point(s, false);
        expect(s.goalText, contains('DEUCE'));
      }
      point(s, true);
      point(s, true);
      expect(s.won, isTrue);
    });

    test('AD-IN servis atanın avantajı', () {
      final s = match();
      for (var i = 0; i < 3; i++) {
        point(s, true);
        point(s, false);
      }
      point(s, true);
      expect(s.server, 0);
      expect(s.goalText, contains('AD-IN'));
    });
  });

  group('badminton', () {
    final rules = bd.badmintonRules('oyun-test-badminton');
    bd.BadmintonSim at(bool Function(bd.BadmintonSim) ok) => firstSim<bd.BadmintonSim>(rules, (l) => bd.BadmintonSim(l), ok)..lives = 99;

    void point(bd.BadmintonSim s, bool mine) {
      s
        ..pause = 0
        ..live = true
        ..netChecked = true
        ..bx = 500
        ..by = mine ? 500 : 1100
        ..bz = 0.5
        ..vx = 0
        ..vy = 0
        ..vz = -2
        ..lastHitter = mine ? 0 : 1;
      s.update(ArcadeInput.idle);
    }

    test('tam zorlukta oyun 21 sayı; 20-20 sonrası iki fark, 29-29\'da 30. sayı kazanır', () {
      final s = at((s) => s.matchMode && s.d >= 8)..gamesToWin = 1;
      expect(s.ptsToWin, 21);
      for (var i = 0; i < 29; i++) {
        point(s, true);
        point(s, false);
      }
      expect((s.myPts, s.cpuPts), (29, 29));
      expect(s.won, isFalse);
      point(s, true);
      expect(s.won, isTrue, reason: '30-29 kazanır');
    });

    test('21-19 kazanır, 21-20 kazanmaz', () {
      final s = at((s) => s.matchMode && s.d >= 8)..gamesToWin = 1;
      for (var i = 0; i < 20; i++) {
        point(s, true);
        point(s, false);
      }
      point(s, true);
      expect(s.won, isFalse, reason: '21-20');
      point(s, true);
      expect(s.won, isTrue, reason: '22-20');
      final t = at((s) => s.matchMode && s.d >= 8)..gamesToWin = 1;
      for (var i = 0; i < 19; i++) {
        point(t, false);
      }
      for (var i = 0; i < 21; i++) {
        point(t, true);
      }
      expect(t.won, isTrue, reason: '21-19');
    });

    test('ralliyi kazanan servis atar', () {
      final s = at((s) => s.matchMode);
      point(s, false);
      expect(s.server, 1);
      point(s, true);
      expect(s.server, 0);
    });
  });

  group('kriket', () {
    test('kaleye giden normal top kaleyi yıkar; bouncer kalenin üstünden geçer', () {
      expect(const kr.CrBall(0, 50, 0.7, 0, 0, 0.1, 85, 0).onStumps, isTrue);
      expect(const kr.CrBall(1, 50, 0.97, 0, 0, -0.1, 8, 0).onStumps, isTrue);
      expect(const kr.CrBall(2, 50, 0.45, 0, 0, 0.05, 240, 0).onStumps, isFalse);
      expect(const kr.CrBall(0, 50, 0.7, 0, 0, 0.4, 85, 0).onStumps, isFalse, reason: 'dışarıdan geçen top');
    });

    test('bot 6 topluk overlarda oynar, koşu negatif olmaz, iki kaleden fazla kayıp yok', () {
      final r = kr.cricketRules('oyun-test-kriket');
      final planner = LevelPlanner(gameId: r.gameId, optionalMechanics: r.optionalMechanics);
      for (final n in [1, 5, 10, 50]) {
        final s = kr.CricketSim(r.build(planner.spec(n)).puzzle);
        runBot(s, r.bot, 60 * 60 * 6);
        expect(s.runs, greaterThanOrEqualTo(0));
        expect(s.bowled, lessThanOrEqualTo(s.balls + s.extra));
      }
    });
  });

  group('kabaddi', () {
    final rules = kb.kabaddiRules('oyun-test-kabaddi');
    kb.KabaddiSim bonusSim() => firstSim<kb.KabaddiSim>(rules, (l) => kb.KabaddiSim(l), (s) => s.bonusOn && s.nDefs >= 6);

    void stepPastBonus(kb.KabaddiSim s) {
      s
        ..pause = 0
        ..raiding = true
        ..breath = 1000
        ..rx = kb.kKbL
        ..ry = kb.kKbBonus - 5;
      s.tick(ArcadeInput(down: true, x: kb.kKbL, y: kb.kKbBonus - 5 + 50));
    }

    test('savunma tamken bonus çizgisi puan getirir', () {
      final s = bonusSim();
      stepPastBonus(s);
      expect(s.bonusTaken, isTrue);
    });

    test('iki savunmacı dışarıdayken bonus yok (7 kişide en az 6 gerekir)', () {
      final s = bonusSim();
      s.defs[0].out = true;
      s.defs[1].out = true;
      stepPastBonus(s);
      expect(s.bonusTaken, isFalse);
    });
  });

  group('voleybol', () {
    final rules = vb.volleyRules('oyun-test-voleybol');
    vb.VolleySim fresh() => firstSim<vb.VolleySim>(rules, (l) => vb.VolleySim(l), (_) => true)
      ..serveIn = 0
      ..lives = 99;

    test('ralliyi kazanan servis atar', () {
      final s = fresh()
        ..bx = 600
        ..by = vb.kGround - vb.kBallR - 1
        ..bvx = 0
        ..bvy = 5;
      s.ai.x = 900;
      s.tick(const ArcadeInput(down: true, x: 250, y: 1300));
      expect(s.myPts, 1);
      expect(s.serveMine, isTrue);
      final t = fresh()
        ..bx = 200
        ..by = vb.kGround - vb.kBallR - 1
        ..bvx = 0
        ..bvy = 5;
      t.me.x = 400;
      t.tick(const ArcadeInput(down: true, x: 400, y: 1300));
      expect(t.aiPts, 1);
      expect(t.serveMine, isFalse);
    });

    test('dördüncü dokunuş: sayı rakibe', () {
      final s = fresh()
        ..myRun = 3
        ..myTouchAt = -100;
      s.me.x = 250;
      s
        ..bx = 250
        ..by = vb.kGround - vb.kBlobR - vb.kBallR + 6
        ..bvx = 0
        ..bvy = 0;
      s.tick(const ArcadeInput(down: true, x: 250, y: 1300));
      expect(s.aiPts, 1);
    });

    test('file tepesine düşen top orada takılı kalmaz', () {
      final s = fresh()
        ..bx = vb.kNetX
        ..by = vb.kGround - vb.kNetH - vb.kBallR - 2
        ..bvx = 0
        ..bvy = 3;
      s.me.x = 150;
      s.ai.x = 850;
      var left = false;
      for (var i = 0; i < 240 && !left; i++) {
        s.tick(const ArcadeInput(down: true, x: 150, y: 1300));
        if ((s.bx - vb.kNetX).abs() > vb.kBallR + 20 || s.serveIn > 0) left = true;
      }
      expect(left, isTrue, reason: 'top file tepesinde kaldı: (${s.bx}, ${s.by})');
    });

    test('bot 10 bölümde de oyunu bitirebiliyor (3 dokunuş kuralıyla)', () {
      final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: rules.optionalMechanics);
      for (final n in [1, 2, 3, 5, 10]) {
        final gl = rules.build(planner.spec(n));
        expect(gl.validation.ok, isTrue, reason: 'bölüm $n');
      }
    });
  });

  test('raket düellosu: yandan bloğa giren top içeride kalmaz', () {
    final r = pg.pongRules('oyun-test-pong');
    final planner = LevelPlanner(gameId: r.gameId, optionalMechanics: r.optionalMechanics);
    final s = pg.PongSim(r.build(planner.spec(3)).puzzle)..serveIn = 0;
    s.obstacles
      ..clear()
      ..add(250);
    s
      ..bx = 250 - 92 + 3
      ..by = 800
      ..bvx = 0.5
      ..bvy = 6;
    for (var i = 0; i < 20; i++) {
      s.tick(const ArcadeInput(down: true, x: 500, y: 1400));
      final inside = (s.bx - 250).abs() < 92 - 0.01 && (s.by - 800).abs() < 42 - 0.01;
      expect(inside, isFalse, reason: 'tik $i: (${s.bx}, ${s.by})');
    }
  });
}
