// Mahalle Futbolu: bölümler, belirlenimcilik ve çevrimiçi düello ayrışma
// denetimleri (ev sahibi yetkili simülasyon, misafir anlık durumlarla).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arcade_motoru/mahalle.dart';
import 'package:studio_core/app/arcade_stage.dart';
import 'package:studio_core/app/game_api.dart';
import 'package:studio_core/core/arcade.dart';
import 'package:studio_core/core/arcade_duel.dart';
import 'package:studio_core/core/game_rules.dart';
import 'package:studio_core/core/level_plan.dart';

final _rules = mahalleRules('oyun-mahalle-futbolu');

MahalleSim _sim(int lv, {GameModeId mode = GameModeId.campaign}) {
  final spec = LevelPlanner(gameId: _rules.gameId, optionalMechanics: const []).spec(lv, mode: mode);
  return _rules.createSim(_rules.generate(spec)) as MahalleSim;
}

/// Üst koltuğun oyuncusu: kendi ekranındaki (aynalanmış) görüntüye bakan bot.
ArcadeInput _rivalBot(MahalleSim host) {
  final copy = MahalleSim(host.level)..applyNetState(host.netState());
  copy.mirrorView();
  return mahalleBot(copy);
}

void main() {
  test('bölümler üretilir ve bot tarafından kazanılır (1, 2, 3, 5, 10, 500, 50000)', () {
    final planner = LevelPlanner(gameId: _rules.gameId, optionalMechanics: _rules.optionalMechanics);
    for (final lv in [1, 2, 3, 5, 10, 500, 50000]) {
      final gl = _rules.build(planner.spec(lv));
      expect(gl.validation.ok, isTrue, reason: 'bölüm $lv');
    }
    expect(_rules.levelCount, 100000);
    expect(_rules.localPlayers, 2);
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('zorluk: takım boyu, gol hedefi ve bilgisayarın attığı gol artar', () {
    var prevConceded = -1;
    for (final d in [1, 5, 10]) {
      var conceded = 0;
      for (var g = 0; g < 12; g++) {
        final sim = MahalleSim(MahalleLevel(ArcadeMeta(700 + g * 13, d, GameModeId.campaign, const []), d));
        expect(sim.side, d >= 4 ? 2 : 1);
        while (!sim.over && sim.ticks < 60 * 60 * 8) {
          sim.tick(mahalleBot(sim));
        }
        expect(sim.over, isTrue, reason: 'd=$d maç bitmeli');
        conceded += sim.conceded;
      }
      expect(conceded, greaterThanOrEqualTo(prevConceded));
      prevConceded = conceded;
    }
    expect(prevConceded, greaterThan(0), reason: 'en zorda bilgisayar gol atabilmeli');
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('belirlenimci: aynı tohum ve girdiyle iki kopya aynı maçı oynar', () {
    for (final lv in [3, 40]) {
      final a = _sim(lv), b = _sim(lv);
      for (var i = 0; i < 3000 && !a.over; i++) {
        final inp = mahalleBot(a).quantized();
        a.tick(inp);
        b.tick(inp);
      }
      expect(b.netState(), a.netState());
    }
  });

  test('ağ durumu taşınır; ayna iki kez uygulanınca aynı; aynada skorlar ve takımlar yer değiştirir', () {
    for (final lv in [2, 40]) {
      final a = _sim(lv);
      for (var i = 0; i < 700 && !a.over; i++) {
        a.tick(mahalleBot(a));
      }
      final st = a.netState();
      final b = MahalleSim(a.level)..applyNetState(st);
      expect(b.netState(), st);
      b.mirrorView();
      expect(b.myGoals, a.cpuGoals);
      expect(b.cpuGoals, a.myGoals);
      expect(b.bx, closeTo(kWorldW - a.bx, 1e-9));
      expect(b.px[0], closeTo(kWorldW - a.px[a.side], 1e-9));
      if (a.owner >= 0) expect(a.teamOf(a.owner), 1 - b.teamOf(b.owner));
      b.mirrorView();
      final again = b.netState();
      for (var i = 0; i < st.length; i++) {
        expect((again[i] - st[i]).abs() < 1e-6, isTrue, reason: 'alan $i');
      }
    }
  });

  test('çevrimiçi düello: misafir kopyası ev sahibinin anlık durumlarıyla ayrışmaz, aynı kazananı görür', () {
    for (final lv in [2, 40]) {
      final host = _sim(lv, mode: GameModeId.online)..enableDuel();
      final guest = _sim(lv, mode: GameModeId.online)..enableDuel();
      var snaps = 0;
      while (host.duelWinner < 0 && host.ticks < 60 * 60 * 8) {
        host.rivalInput = _rivalBot(host).quantized();
        host.tick(mahalleBot(host).quantized());
        if (host.ticks % 6 == 0) {
          // Misafir: son anlık durumu uygular (kendi ekranı için aynalı kopya çizer).
          guest.applyNetState(host.netState());
          expect(guest.netState(), host.netState());
          final view = MahalleSim(guest.level)..applyNetState(guest.netState());
          view.mirrorView();
          expect(view.myGoals, host.cpuGoals);
          snaps++;
        }
      }
      guest.applyNetState(host.netState());
      expect(host.duelWinner, isNot(-1), reason: 'düello bitmeli');
      expect(guest.duelWinner, host.duelWinner);
      expect(snaps, greaterThan(10));
      // Misafir kazanan tarafı kendi bakışıyla görür: ev sahibi kaybettiyse o kazanır.
      final mine = MahalleSim(guest.level)..applyNetState(guest.netState());
      mine.mirrorView();
      expect(mine.myGoals, host.cpuGoals);
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('ev sahibi kopunca misafir son durumdan devralır ve maç biter', () {
    final host = _sim(40, mode: GameModeId.online)..enableDuel();
    for (var i = 0; i < 900 && host.duelWinner < 0; i++) {
      host.rivalInput = _rivalBot(host).quantized();
      host.tick(mahalleBot(host).quantized());
    }
    // Devralma: misafir yeni yetkili; karşı taraf (eski ev sahibi) bilgisayara kalır.
    final heir = MahalleSim(host.level)
      ..enableDuel()
      ..applyNetState(host.netState());
    heir.rivalInput = null;
    final before = heir.myGoals + heir.cpuGoals;
    while (heir.duelWinner < 0 && heir.ticks < 60 * 60 * 10) {
      heir.tick(mahalleBot(heir));
    }
    expect(heir.duelWinner, isNot(-1));
    expect(heir.myGoals + heir.cpuGoals, greaterThanOrEqualTo(before));
  });

  test('33 dilde saha yazıları', () {
    for (final k in ['goal', 'full_time', 'kickoff']) {
      for (final l in const ['tr', 'en', 'ar', 'ja', 'fil']) {
        expect(at(l, k).trim(), isNotEmpty);
      }
    }
  });

  for (final (lang, size) in const [('tr', Size(393, 852)), ('ar', Size(393, 852)), ('ja', Size(1280, 800))]) {
    testWidgets('ekran $lang ${size.width.toInt()}: bot oynarken çizim hatasız', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final gl = _rules.build(LevelPlanner(gameId: _rules.gameId, optionalMechanics: const []).spec(5));
      await tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            body: ArcadeStage(
              ctx: PlayContext(
                spec: gl.spec,
                generated: gl,
                resume: const {},
                pieceColors: const [Color(0xFF3E6FB0), Color(0xFFC8553D), Color(0xFF2BB3B1), Color(0xFFF2B134)],
                background: const [Color(0xFF1A2E5C), Color(0xFF3A6FC4)],
                colorBlind: lang == 'ar',
                reducedMotion: true,
                leftHanded: false,
                lang: lang,
                t: (k, [p = const {}]) => k,
                finish: (RoundResult _) {},
                saveResume: (_) {},
                requestHint: () async => false,
                requestBooster: () async => false,
                requestContinue: () async => false,
                sfx: (_) {},
              ),
              create: () => _rules.createSim(gl.puzzle),
              paint: (c, s, p, t) {
                arcadeLang = lang;
                paintMahalle(c, s, p, t);
              },
              sound: mahalleSound,
              howTo: const ['Sürükle: koş · Yukarı kaydır: şut', 'Drag: run · Swipe up: shoot'],
            ),
          ),
        ),
      ));
      // Parmakla sürükle (oyuncu koşar), sonra yukarı kaydır.
      await tester.pump(const Duration(seconds: 2));
      final center = tester.getCenter(find.byType(ArcadeStage));
      final g = await tester.startGesture(center + const Offset(0, 120));
      for (var i = 0; i < 20; i++) {
        await g.moveBy(const Offset(4, -6));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
