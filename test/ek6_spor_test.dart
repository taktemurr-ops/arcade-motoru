// EK6 kural tamamlama, spor:
// Kriket — MCC Kriket Kuralları 2017: Law 21 (no-ball: 1 koşu, top sayılmaz,
// bu topta kale/tutulma/LBW ile çıkış yok), Law 22 (wide: erişilemeyen top, 1
// koşu, top sayılmaz; sopa değerse wide değil), Law 36 (LBW: bacak tarafında
// kale dışına seken top LBW olamaz); serbest vuruş: ICC sınırlı over oyun
// koşulu (no-ball'dan sonraki top).
// Kabaddi — Pro Kabaddi "Understanding the game of kabaddi" ve
// en.wikipedia.org/wiki/Kabaddi: her dokunuş/yakalama puanı bir oyuncuyu geri
// getirir (ilk çıkan ilk), bonus getirmez; akıncı baulk çizgisini geçmeli.
import 'package:arcade_motoru/kabaddi.dart' as kb;
import 'package:arcade_motoru/kriket.dart' as kr;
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
  group('kriket: wide, no-ball, serbest vuruş, LBW', () {
    final rules = kr.cricketRules('oyun-test-kriket');
    kr.CricketSim fresh() => firstSim<kr.CricketSim>(rules, (l) => kr.CricketSim(l), (s) => s.balls > 0)..lives = 9;

    /// Topu ver ve [tapAt] tikinde (null: hiç) vur; top bitene kadar ilerlet.
    void bowl(kr.CricketSim s, kr.CrBall b, {int? tapAt, double y = 1200}) {
      s
        ..wait = 0
        ..ball = b
        ..bt = 0
        ..swung = false
        ..shotQ = 0;
      if (b.noBall) s.noBalls++;
      for (var g = 0; g < 400 && s.ball != null; g++) {
        final tap = tapAt != null && s.bt + 1 == tapAt;
        s.tick(tap ? kr.tapAt(500, y) : ArcadeInput.idle);
      }
    }

    const onStumps = kr.CrBall(0, 50, 0.7, 0, 0, 0.05, 85, 0);
    const wideBall = kr.CrBall(0, 50, 0.7, 0, 0.35, 0.72, 85, 0);

    test('wide: 1 koşu, top overa sayılmaz', () {
      final s = fresh();
      final left = s.ballsLeft, runs = s.runs;
      expect(wideBall.wide, isTrue);
      bowl(s, wideBall);
      expect(s.result, -6);
      expect(s.runs, runs + 1);
      expect(s.ballsLeft, left, reason: 'yeniden atılır');
      expect(s.wides, 1);
    });

    test('wide topa sopa değerse wide değil, top sayılır', () {
      final s = fresh();
      final left = s.ballsLeft;
      bowl(s, wideBall, tapAt: wideBall.t);
      expect(s.wides, 0);
      expect(s.ballsLeft, left - 1);
    });

    test('no-ball: 1 koşu, top sayılmaz, ıskada kale yıkılmaz; sonraki top serbest vuruş', () {
      final s = fresh();
      final left = s.ballsLeft, runs = s.runs, outs = s.outs;
      bowl(s, onStumps.withNoBall(), tapAt: 31); // erken: ıska
      expect(s.swung, isTrue);
      expect(s.outs, outs);
      expect(s.runs, runs + 1);
      expect(s.ballsLeft, left);
      expect(s.freeHit, isTrue);
      // Serbest vuruş: bırakılan kaleye giden top LBW değil.
      bowl(s, onStumps);
      expect(s.result, -8);
      expect(s.outs, outs);
      expect(s.freeHit, isFalse);
    });

    test('LBW: vuruş denemeden kaleye giden top bacağa çarparsa çıkış', () {
      final s = fresh();
      bowl(s, onStumps);
      expect(s.result, -7);
      expect(s.outs, 1);
      expect(s.lbws, 1);
    });

    test('bacak tarafında kale dışına seken top LBW olamaz', () {
      const legSide = kr.CrBall(3, 60, 0.72, -0.2, -0.4, 0.05, 70, 0);
      expect(legSide.onStumps, isTrue);
      expect(legSide.pitchedOutsideLeg, isTrue);
      final s = fresh();
      bowl(s, legSide);
      expect(s.result, -8);
      expect(s.outs, 0);
    });

    test('vuruş deneyip ıskalayınca kale yıkılır (bowled)', () {
      final s = fresh();
      bowl(s, onStumps, tapAt: 31);
      expect(s.result, -2);
      expect(s.outs, 1);
    });

    test('bot-bot: 150 bölüm biter; wide ve no-ball görülür, bot wide bırakır', () {
      final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: rules.optionalMechanics);
      var wides = 0, nb = 0, done = 0, goals = 0;
      for (var n = 1; n <= 150; n++) {
        final s = kr.CricketSim(rules.build(planner.spec(n)).puzzle);
        runBot(s, rules.bot, 60 * 60 * 8);
        if (s.level.goal) {
          goals++;
          if (s.over) done++;
        }
        wides += s.wides;
        nb += s.noBalls;
        expect(s.lbws, 0, reason: 'bot kaleye giden topu bırakmaz');
        expect(s.runs, greaterThanOrEqualTo(s.extras));
      }
      expect(done, goals);
      expect(goals, greaterThan(100));
      expect(wides, greaterThan(0));
      expect(nb, greaterThan(0));
      // ignore: avoid_print
      print('kriket bot-bot: 150 bölüm, $wides wide, $nb no-ball');
    });
  });

  group('kabaddi: dirilme ve baulk çizgisi', () {
    final rules = kb.kabaddiRules('oyun-test-kabaddi');
    kb.KabaddiSim fresh() => firstSim<kb.KabaddiSim>(rules, (l) => kb.KabaddiSim(l), (s) => s.nDefs >= 5 && !s.meta.zen);

    void returnHome(kb.KabaddiSim s, {required bool baulk}) {
      s
        ..pause = 0
        ..raiding = true
        ..breath = 1000
        ..crossedBaulk = baulk
        ..rx = 500
        ..ry = kb.kKbMid + 5;
      s.tick(kb.holdAt(500, kb.kKbMid + 120 + 50));
    }

    test('baulk çizgisini geçmeden ve dokunmadan dönen akıncı çıkar', () {
      final s = fresh();
      final lives = s.lives;
      returnHome(s, baulk: false);
      expect(s.raiding, isFalse);
      expect(s.baulkOuts, 1);
      expect(s.why, 3);
      expect(s.lives, lives - 1);
    });

    test('baulk geçildiyse boş akın çıkış değil', () {
      final s = fresh();
      final lives = s.lives;
      returnHome(s, baulk: true);
      expect(s.baulkOuts, 0);
      expect(s.lives, lives);
    });

    test('dokunuş baulk geçmeden de puandır ve bir oyuncuyu geri getirir', () {
      final s = fresh()..lives = 1;
      s.defs.first.touched = true;
      returnHome(s, baulk: false);
      expect(s.baulkOuts, 0);
      expect(s.points, greaterThanOrEqualTo(1));
      expect(s.lives, 2);
      expect(s.revivedUs, 1);
    });

    test('bonus puanı oyuncu getirmez; sahada en çok başlangıç kadar oyuncu', () {
      final s = fresh()..lives = 1;
      s.bonusTaken = true;
      returnHome(s, baulk: true);
      expect(s.bonuses, 1);
      expect(s.lives, 1);
      final t = fresh();
      for (final d in t.defs.take(2)) {
        d.touched = true;
      }
      returnHome(t, baulk: true);
      expect(t.lives, t.maxLives);
    });

    test('savunma puanı: ilk çıkan savunmacı geri gelir', () {
      final s = fresh();
      s.defs[0]
        ..out = true
        ..outAt = 2;
      s.defs[1]
        ..out = true
        ..outAt = 1;
      s
        ..pause = 0
        ..raiding = true
        ..breath = 1
        ..rx = 500
        ..ry = 700;
      s.tick(ArcadeInput.idle);
      expect(s.why, 2);
      expect(s.defs[1].out, isFalse, reason: 'ilk çıkan');
      expect(s.defs[0].out, isTrue);
      expect(s.revivedThem, 1);
    });

    test('bot-bot: 120 bölüm biter; dirilme görülür, can sınırı aşılmaz', () {
      final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: rules.optionalMechanics);
      var revUs = 0, revThem = 0, done = 0, goals = 0;
      for (var n = 1; n <= 120; n++) {
        final s = kb.KabaddiSim(rules.build(planner.spec(n)).puzzle);
        // Yarısında takımdan iki oyuncu çıkmış başlar: dokunuşlar onları geri getirmeli.
        if (n.isEven && !s.meta.zen) s.lives = 1;
        runBot(s, rules.bot, 60 * 60 * 8);
        if (s.level.goal) {
          goals++;
          if (s.over) done++;
        }
        revUs += s.revivedUs;
        revThem += s.revivedThem;
        expect(s.lives, lessThanOrEqualTo(s.maxLives));
      }
      expect(done, goals);
      expect(revUs, greaterThan(0));
      // ignore: avoid_print
      print('kabaddi bot-bot: 120 bölüm, dirilme biz $revUs / onlar $revThem');
    });
  });
}
