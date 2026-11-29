// Oyun testi görüntüleri: her oyun motorun botuyla 1, 2, 3, 5, 10, 500 ve
// 50.000. bölümlerde baştan sona oynanır; açılış, oyun ortası ve son kare bir
// görüntü sayfasında (sütunlar bölümler, satırlar kareler), 5. bölümün oyun
// ortası büyük olarak yazılır. Sonuçlar "SONUC|" satırlarıyla basılır.
// Yalnız "shots" işinde çalışır: flutter test --tags shots --run-skipped
@Tags(['shots'])
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arcade_motoru/arena.dart' as arena;
import 'package:arcade_motoru/atis.dart' as atis;
import 'package:arcade_motoru/balik.dart' as balik;
import 'package:arcade_motoru/futbol.dart' as futbol;
import 'package:arcade_motoru/istila.dart' as istila;
import 'package:arcade_motoru/kanat.dart' as kanat;
import 'package:arcade_motoru/kosu.dart' as kosu;
import 'package:arcade_motoru/kovalamaca.dart' as kovalamaca;
import 'package:arcade_motoru/kule.dart' as kule;
import 'package:arcade_motoru/savunma.dart' as savunma;
import 'package:arcade_motoru/surus.dart' as surus;
import 'package:arcade_motoru/tenis.dart' as tenis;
import 'package:arcade_motoru/tugla.dart' as tugla;
import 'package:arcade_motoru/yilan.dart' as yilan;
import 'package:arcade_motoru/yolgecme.dart' as yolgecme;
import 'package:arcade_motoru/ziplama.dart' as ziplama;
import 'package:arcade_motoru/asteroit.dart' as asteroit;
import 'package:arcade_motoru/pong.dart' as pong;
import 'package:arcade_motoru/balon.dart' as balon;
import 'package:arcade_motoru/meyve.dart' as meyve;
import 'package:arcade_motoru/kostebek.dart' as kostebek;
import 'package:arcade_motoru/refleks.dart' as refleks;
import 'package:arcade_motoru/nisan.dart' as nisan;
import 'package:arcade_motoru/galeri.dart' as galeri;
import 'package:arcade_motoru/dinozor.dart' as dinozor;
import 'package:arcade_motoru/kaykay.dart' as kaykay;
import 'package:arcade_motoru/kayak.dart' as kayak;
import 'package:arcade_motoru/ucak.dart' as ucak;
import 'package:arcade_motoru/helezon.dart' as helezon;
import 'package:arcade_motoru/renk.dart' as renk;
import 'package:arcade_motoru/bicak.dart' as bicak;
import 'package:arcade_motoru/ayinis.dart' as ayinis;
import 'package:arcade_motoru/fuze.dart' as fuze;
import 'package:arcade_motoru/topcu.dart' as topcu;
import 'package:arcade_motoru/sapan.dart' as sapan;
import 'package:arcade_motoru/ipkesme.dart' as ipkesme;
import 'package:arcade_motoru/egik.dart' as egik;
import 'package:arcade_motoru/delik.dart' as delik;
import 'package:arcade_motoru/voleybol.dart' as voleybol;
import 'package:arcade_motoru/pinbol.dart' as pinbol;
import 'package:arcade_motoru/isik.dart' as isik;
import 'package:arcade_motoru/bomba.dart' as bomba;
import 'package:arcade_motoru/kazi.dart' as kazi;
import 'package:arcade_motoru/kaya.dart' as kaya;
import 'package:arcade_motoru/alan.dart' as alan;
import 'package:arcade_motoru/yolcu.dart' as yolcu;
import 'package:arcade_motoru/kirkayak.dart' as kirkayak;
import 'package:arcade_motoru/mermi.dart' as mermi;
import 'package:arcade_motoru/platform.dart' as platform;
import 'package:arcade_motoru/tank.dart' as tank;
import 'package:arcade_motoru/yilanio.dart' as yilanio;
import 'package:arcade_motoru/hiper.dart' as hiper;
import 'package:arcade_motoru/denge.dart' as denge;
import 'package:arcade_motoru/tepe.dart' as tepe;
import 'package:arcade_motoru/kriket.dart' as kriket;
import 'package:arcade_motoru/kalabalik.dart' as kalabalik;
import 'package:arcade_motoru/kabaddi.dart' as kabaddi;
import 'package:arcade_motoru/badminton.dart' as badminton;
import 'package:arcade_motoru/ucurtma.dart' as ucurtma;
import 'package:arcade_motoru/mahalle.dart' as mahalle;
import 'package:studio_core/app/arcade_stage.dart';
import 'package:studio_core/core/arcade.dart';
import 'package:studio_core/core/level_plan.dart';

typedef _Paint = void Function(Canvas c, ArcadeSim s, ArcadePalette p, double t);

class _G {
  final String id;
  final ArcadeRules Function() rules;
  final _Paint paint;
  const _G(this.id, this.rules, this.paint);
}

Future<void> _fonts() async {
  Future<void> load(String family, Iterable<File> files) async {
    final l = FontLoader(family);
    var n = 0;
    for (final f in files) {
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      n++;
    }
    if (n > 0) await l.load();
  }

  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  final mf = Directory('${artifacts.path}/material_fonts');
  if (mf.existsSync()) {
    final all = mf.listSync().whereType<File>().toList();
    await load('Roboto', all.where((f) => f.path.contains('Roboto-') && f.path.endsWith('.ttf')));
  }
}

const _palette = ArcadePalette(
  [Color(0xFF3E6FB0), Color(0xFFC8553D), Color(0xFF2BB3B1), Color(0xFFF2B134), Color(0xFF7B5EA7), Color(0xFF55A630)],
  [Color(0xFF1A2E5C), Color(0xFF3A6FC4)],
  false,
  false,
);

ui.Picture _frame(_G g, ArcadeSim sim, double scale) {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.scale(scale);
  c.clipRect(const Rect.fromLTWH(0, 0, kWorldW, kWorldH));
  c.drawRect(
    const Rect.fromLTWH(0, 0, kWorldW, kWorldH),
    Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _palette.background)
          .createShader(const Rect.fromLTWH(0, 0, kWorldW, kWorldH)),
  );
  g.paint(c, sim, _palette, sim.ticks / 60.0);
  return rec.endRecording();
}

Future<void> _png(ui.Picture pic, int w, int h, String name) async {
  final img = await pic.toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _fonts();
  });

  final games = <_G>[
    _G('oyun-yilan', () => yilan.SnakeRules('oyun-yilan'), yilan.paintSnake),
    _G('oyun-tugla-kirma', () => tugla.BrickRules('oyun-tugla-kirma'), tugla.paintBricks),
    _G('oyun-uzay-atisi', () => arena.ShooterRules('oyun-uzay-atisi'), arena.paintArena),
    _G('oyun-uzay-istilacilari', () => istila.InvadersRules('oyun-uzay-istilacilari'), istila.paintInvaders),
    _G('oyun-asteroit', () => asteroit.asteroidRules('oyun-asteroit'), asteroit.paintAsteroids),
    _G('oyun-raket-duellosu', () => pong.pongRules('oyun-raket-duellosu'), pong.paintPong),
    _G('oyun-labirent-kovalamaca', () => kovalamaca.MazeRules('oyun-labirent-kovalamaca'), kovalamaca.paintMaze),
    _G('oyun-kirkayak', () => kirkayak.centRules('oyun-kirkayak'), kirkayak.paintCent),
    _G('oyun-fuze-savunmasi', () => fuze.missileRules('oyun-fuze-savunmasi'), fuze.paintMissiles),
    _G('oyun-tank-savasi', () => tank.tankRules('oyun-tank-savasi'), tank.paintTank),
    _G('oyun-mermi-yagmuru', () => mermi.hellRules('oyun-mermi-yagmuru'), mermi.paintHell),
    _G('oyun-pinbol', () => pinbol.pinballRules('oyun-pinbol'), pinbol.paintPinball),
    _G('oyun-sonsuz-kosu', () => kosu.NinjaRules('oyun-sonsuz-kosu'), kosu.paintRun),
    _G('oyun-dinozor-kosusu', () => dinozor.dinoRules('oyun-dinozor-kosusu'), dinozor.paintDino),
    _G('oyun-kaykay-sorf-kosusu', () => kaykay.skateRules('oyun-kaykay-sorf-kosusu'), kaykay.paintSkate),
    _G('oyun-sonsuz-ziplama', () => ziplama.BounceRules('oyun-sonsuz-ziplama'), ziplama.paintBounce),
    _G('oyun-kanat-cirpma', () => kanat.FlappyRules('oyun-kanat-cirpma'), kanat.paintFlappy),
    _G('oyun-kagit-ucak-suzulme', () => ucak.planeRules('oyun-kagit-ucak-suzulme'), ucak.paintPlane),
    _G('oyun-platform-oyunu', () => platform.platformRules('oyun-platform-oyunu'), platform.paintSide),
    _G('oyun-kos-ve-ates-et', () => platform.runGunRules('oyun-kos-ve-ates-et'), platform.paintSide),
    _G('oyun-yol-gecme', () => yolgecme.CrossyRules('oyun-yol-gecme'), yolgecme.paintCrossy),
    _G('oyun-kayak-slalom', () => kayak.skiRules('oyun-kayak-slalom'), kayak.paintSki),
    _G('oyun-helezon-dusus', () => helezon.helixRules('oyun-helezon-dusus'), helezon.paintHelix),
    _G('oyun-renk-gecisi', () => renk.colorRules('oyun-renk-gecisi'), renk.paintColor),
    _G('oyun-mini-golf', () => atis.MiniGolfRules('oyun-mini-golf'), atis.paintShot),
    _G('oyun-bowling', () => atis.BowlingRules('oyun-bowling'), atis.paintShot),
    _G('oyun-basketbol-atisi', () => atis.BasketballRules('oyun-basketbol-atisi'), atis.paintShot),
    _G('oyun-penalti-atisi', () => atis.PenaltyRules('oyun-penalti-atisi'), atis.paintShot),
    _G('oyun-dart', () => atis.DartsRules('oyun-dart'), atis.paintShot),
    _G('oyun-okculuk', () => atis.ArcheryRules('oyun-okculuk'), atis.paintShot),
    _G('oyun-parmak-futbolu', () => futbol.FootballRules('oyun-parmak-futbolu'), futbol.paintSoccer),
    _G('oyun-tenis', () => tenis.TennisRules('oyun-tenis'), tenis.paintRally),
    _G('oyun-voleybol', () => voleybol.volleyRules('oyun-voleybol'), voleybol.paintVolley),
    _G('oyun-balon-patlatma', () => balon.balloonRules('oyun-balon-patlatma'), balon.paintBalloons),
    _G('oyun-meyve-kesme', () => meyve.fruitRules('oyun-meyve-kesme'), meyve.paintFruits),
    _G('oyun-kostebek-vurma', () => kostebek.moleRules('oyun-kostebek-vurma'), kostebek.paintMoles),
    _G('oyun-refleks-testi', () => refleks.reflexRules('oyun-refleks-testi'), refleks.paintReflex),
    _G('oyun-nisan-antrenmani', () => nisan.aimRules('oyun-nisan-antrenmani'), nisan.paintAim),
    _G('oyun-atis-galerisi', () => galeri.galleryRules('oyun-atis-galerisi'), galeri.paintGallery),
    _G('oyun-bicak-firlatma', () => bicak.knifeRules('oyun-bicak-firlatma'), bicak.paintKnife),
    _G('oyun-kule-kurma', () => kule.StackRules('oyun-kule-kurma'), kule.paintStack),
    _G('oyun-denge-kulesi', () => denge.balanceRules('oyun-denge-kulesi'), denge.paintBalance),
    _G('oyun-hiper-gundelik-mekanik-paketi', () => hiper.hyperRules('oyun-hiper-gundelik-mekanik-paketi'), hiper.paintHyper),
    _G('oyun-balik-tutma', () => balik.FishRules('oyun-balik-tutma'), (c, s, p, t) => balik.paintFish(c, s, p, t, 'tr')),
    _G('oyun-sapan-atisi', () => sapan.slingRules('oyun-sapan-atisi'), sapan.paintSling),
    _G('oyun-topcu-duellosu', () => topcu.artilleryRules('oyun-topcu-duellosu'), topcu.paintArtillery),
    _G('oyun-ip-kesme', () => ipkesme.ropeRules('oyun-ip-kesme'), ipkesme.paintRope),
    _G('oyun-egik-labirent', () => egik.tiltRules('oyun-egik-labirent'), egik.paintTilt),
    _G('oyun-ay-a-inis', () => ayinis.landerRules('oyun-ay-a-inis'), ayinis.paintLander),
    _G('oyun-delik-buyutme', () => delik.holeRules('oyun-delik-buyutme'), delik.paintHole),
    _G('oyun-ustten-yaris', () => surus.TrafficRules('oyun-ustten-yaris'), (c, s, p, t) => surus.paintRoad(c, s, p, t, 'tr', surus.kTrafficTheme)),
    _G('oyun-2b-park-etme', () => surus.ParkingRules('oyun-2b-park-etme'), (c, s, p, t) => surus.paintPark(c, s, p, t, 'tr', surus.kParkTheme)),
    _G('oyun-alan-kapma', () => alan.paperRules('oyun-alan-kapma'), alan.paintPaper),
    _G('oyun-yilan-io', () => yilanio.snakeIoRules('oyun-yilan-io'), yilanio.paintSnakeIo),
    _G('oyun-isik-motoru', () => isik.tronRules('oyun-isik-motoru'), isik.paintTron),
    _G('oyun-bomba-labirenti', () => bomba.bomberRules('oyun-bomba-labirenti'), bomba.paintBomber),
    _G('oyun-kazi-kazi', () => kazi.digRules('oyun-kazi-kazi'), kazi.paintDig),
    _G('oyun-kaya-dusmesi', () => kaya.boulderRules('oyun-kaya-dusmesi'), kaya.paintBoulder),
    _G('oyun-yolcu-yonlendirme', () => yolcu.lemRules('oyun-yolcu-yonlendirme'), yolcu.paintLem),
    _G('oyun-kule-savunmasi', () => savunma.TdRules('oyun-kule-savunmasi'), savunma.paintTd),
    _G('oyun-kalabalik-kosusu', () => kalabalik.crowdRules('oyun-kalabalik-kosusu'), kalabalik.paintCrowd),
    _G('oyun-kriket-vurusu', () => kriket.cricketRules('oyun-kriket-vurusu'), kriket.paintCricket),
    _G('oyun-badminton', () => badminton.badmintonRules('oyun-badminton'), badminton.paintBadminton),
    _G('oyun-kabaddi-baskini', () => kabaddi.kabaddiRules('oyun-kabaddi-baskini'), kabaddi.paintKabaddi),
    _G('oyun-ucurtma-savasi', () => ucurtma.kiteRules('oyun-ucurtma-savasi'), ucurtma.paintKite),
    _G('oyun-mahalle-futbolu', () => mahalle.mahalleRules('oyun-mahalle-futbolu'), mahalle.paintMahalle),
    _G('oyun-tepe-tirmanisi', () => tepe.hillClimbRules('oyun-tepe-tirmanisi'), tepe.paintHillClimb),
  ];
  final only = Platform.environment['SHOTS_ONLY'] ?? '';
  final levels = (Platform.environment['SHOTS_LEVELS'] ?? '1,2,3,5,10,500,50000').split(',').map(int.parse).toList();
  const cw = 160.0, ch = 256.0;

  for (final g in games) {
    if (only.isNotEmpty && !only.split(',').contains(g.id)) continue;
    test(g.id, timeout: const Timeout(Duration(minutes: 20)), () async {
      final rules = g.rules();
      final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: rules.optionalMechanics);
      final rec = ui.PictureRecorder();
      final sheet = Canvas(rec);
      sheet.drawRect(Rect.fromLTWH(0, 0, cw * levels.length, ch * 3), Paint()..color = const Color(0xFF111111));
      for (var li = 0; li < levels.length; li++) {
        final lv = levels[li];
        final gl = rules.build(planner.spec(lv));
        final max = rules.maxTicks(gl.puzzle);
        var sim = rules.createSim(gl.puzzle);
        while (!sim.over && sim.ticks < max) {
          sim.tick(rules.bot(sim));
        }
        final total = sim.ticks;
        // ignore: avoid_print
        print('SONUC|${g.id}|L$lv|d=${gl.spec.difficulty}|won=${sim.won}|sn=${(total / 60).toStringAsFixed(0)}'
            '|skor=${sim.score}|can=${sim.lives}|yildiz=${sim.stars}|hedef=${sim.goalText}');
        final at = [math.min(45, total), (total * 0.45).round(), total];
        sim = rules.createSim(gl.puzzle);
        for (var k = 0; k < 3; k++) {
          while (sim.ticks < at[k] && !sim.over) {
            sim.tick(rules.bot(sim));
          }
          final pic = _frame(g, sim, 1);
          sheet.save();
          sheet.translate(li * cw, k * ch);
          sheet.scale(cw / kWorldW);
          sheet.drawPicture(pic);
          sheet.restore();
          if (lv == levels[math.min(3, levels.length - 1)] && k == 1) {
            await _png(_frame(g, sim, 0.4), 400, 640, '${g.id}_orta');
          }
        }
      }
      final img = await rec.endRecording().toImage((cw * levels.length).round(), (ch * 3).round());
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/shots').createSync(recursive: true);
      File('build/shots/${g.id}_sayfa.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }
}
