import 'dart:math' as math;

import 'package:studio_core/core/arcade.dart';
import 'package:studio_core/core/arcade_duel.dart';

/// Mahalle Futbolu: üstten görünüm, asfalt sokakta taş kaleli 1'e 1 ya da
/// 2'ye 2 maç. Kaleci yok, saha duvarla çevrili (top duvardan seker). Alt
/// takım oyuncunun, üst takım rakibin (bilgisayar ya da çevrimiçi rakip).
/// Parmağı sürükle: topa en yakın oyuncun parmağın üstüne koşar; top
/// ayağındayken yukarı kaydır: şut; dokun: takım arkadaşına pas (1'e 1'de
/// şut). Rakip topu taşıyana değerse topu kapar.
const double kMfL = 70, kMfR = 930, kMfT = 170, kMfB = 1430;
const double kMfGoalL = 395, kMfGoalR = 605;
const double kMfPlayerR = 32, kMfBallR = 15;
const double kMfReach = 50, kMfSpeed = 9, kMfShot = 23, kMfFriction = 0.982;

/// Ayak ile parmak arası: oyuncu parmağın biraz üstünde koşar (parmak örtmesin).
const double kMfFingerLift = 60;

class MahalleLevel {
  final ArcadeMeta meta;
  final int d;

  /// Takım başına oyuncu (1 ya da 2).
  final int side;
  final int goalsToWin;
  final int theme;
  MahalleLevel(this.meta, this.d)
      : side = d >= 4 ? 2 : 1,
        goalsToWin = d <= 3 ? 3 : (d <= 7 ? 4 : 5),
        theme = meta.seed % 3;
}

class MahalleSim extends ArcadeSim implements DuelSim {
  final MahalleLevel level;

  /// Oyuncular: 0..side-1 alt takım, side..2*side-1 üst takım.
  late final List<double> px, py, fx, fy;
  double bx = 500, by = 800, bvx = 0, bvy = 0;
  int owner = -1;

  /// Topu yeni kaybeden oyuncu kısa süre geri alamaz.
  int lostBy = -1, lostCd = 0;
  int myGoals = 0, cpuGoals = 0;
  int pause = 0, kickoffSide = 0;
  int activeA = 0, activeB = 0;
  int cpuThink = 0;

  /// Başlama vuruşundan sonraki tikler: karşı takım topa giremez, kimse
  /// şut çekemez.
  int freeze = 0;
  double cpuTx = 500, cpuTy = 400;
  int goals = 0, matchesWon = 0, tackles = 0, shots = 0, conceded = 0;
  int lastEvent = 0; // 1 vuruş, 2 gol attın, 3 gol yedin, 4 top kapma, 5 duvar
  int flash = 0, flashTicks = 0; // 1 GOL, 2 GOL ×, 3 MAÇ, 4 MAÇ ×
  int kickAt = -100, rivalKickAt = -100;
  ArcadeInput? _rival;
  bool duel = false;

  MahalleSim(this.level) : super(level.meta, lives: level.meta.goal ? 1 : 3) {
    final n = level.side * 2;
    px = List.filled(n, 500);
    py = List.filled(n, 800);
    fx = List.filled(n, 0);
    fy = List.filled(n, 0);
    // İlk başlama vuruşu yazı-tura (tohumdan; çevrimiçide iki cihaz aynı).
    _kickoff(level.meta.seed.isOdd ? 1 : 0);
  }

  int get d => level.d;
  int get side => level.side;
  int get n => side * 2;
  bool get matchMode => meta.goal;
  int teamOf(int i) => i < side ? 0 : 1;

  // ---- takım bakışı: üst takım için dünya ters çevrilir ----
  double lx(int t, double x) => t == 0 ? x : kWorldW - x;
  double ly(int t, double y) => t == 0 ? y : kWorldH - y;

  void _kickoff(int conceding) {
    // Diziliş: orta saha; gol yiyen takım başlar.
    for (var i = 0; i < n; i++) {
      final t = teamOf(i);
      final k = i % side;
      final x = side == 1 ? 500.0 : (k == 0 ? 400.0 : 640.0);
      final y = side == 1 ? 1050.0 : (k == 0 ? 960.0 : 1180.0);
      px[i] = lx(t, x);
      py[i] = ly(t, y);
      fx[i] = 0;
      fy[i] = t == 0 ? -1 : 1;
    }
    kickoffSide = conceding;
    final starter = conceding == 0 ? 0 : side;
    px[starter] = 500;
    py[starter] = conceding == 0 ? 860 : kWorldH - 860;
    bx = 500;
    by = 800;
    bvx = bvy = 0;
    owner = -1;
    lostBy = -1;
    lostCd = 0;
    activeA = 0;
    activeB = side;
    freeze = 45;
  }

  void _say(int f) {
    flash = f;
    flashTicks = 70;
  }

  @override
  void update(ArcadeInput input) {
    lastEvent = 0;
    if (flashTicks > 0) flashTicks--;
    if (lostCd > 0) lostCd--;
    if (pause > 0) {
      pause--;
      if (pause == 0) _kickoff(kickoffSide);
      return;
    }
    _pickActive();
    if (freeze > 0) freeze--;
    _human(0, input);
    final r = _rival;
    if (r != null) {
      // Rakibin girdisi kendi ekranının (altta olduğu) bakışıyla gelir;
      // [_human] takım bakışını dünyaya kendisi çevirir.
      _human(1, r);
    } else {
      _cpu();
    }
    _support(0);
    _support(1);
    _collide();
    _ball();
  }

  /// Topa en yakın oyuncu etkin olur (top ayağındaysa değişmez).
  void _pickActive() {
    int nearest(int t, int cur) {
      if (owner >= 0 && teamOf(owner) == t) return owner;
      var best = cur;
      var bd = _dist2(cur);
      for (var i = t * side; i < (t + 1) * side; i++) {
        final dd = _dist2(i);
        if (dd + 2500 < bd) {
          bd = dd;
          best = i;
        }
      }
      return best;
    }

    activeA = nearest(0, activeA);
    activeB = nearest(1, activeB);
  }

  double _dist2(int i) => (px[i] - bx) * (px[i] - bx) + (py[i] - by) * (py[i] - by);

  void _runTo(int i, double tx, double ty, double sp) {
    final dx = tx - px[i], dy = ty - py[i];
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 0.5) return;
    final step = math.min(sp, dist);
    px[i] += dx / dist * step;
    py[i] += dy / dist * step;
    fx[i] = dx / dist;
    fy[i] = dy / dist;
    px[i] = clampD(px[i], kMfL + kMfPlayerR, kMfR - kMfPlayerR);
    py[i] = clampD(py[i], kMfT + kMfPlayerR, kMfB - kMfPlayerR);
  }

  /// Parmakla oynayan takım ([t]); girdi o takımın kendi bakışıyla (altta).
  void _human(int t, ArcadeInput i) {
    final a = t == 0 ? activeA : activeB;
    if (i.down && i.hasPointer) {
      _runTo(a, lx(t, i.x), ly(t, i.y - kMfFingerLift), kMfSpeed);
    } else if (i.dirX != 0 || i.dirY != 0) {
      _runTo(a, px[a] + (t == 0 ? 1 : -1) * i.dirX * 40, py[a] + (t == 0 ? 1 : -1) * i.dirY * 40, kMfSpeed);
    }
    if (owner == a) {
      if (i.swipe == 0) {
        _shoot(a, err: 0);
      } else if (i.tap) {
        if (side == 2) {
          _pass(a);
        } else {
          _shoot(a, err: 0);
        }
      }
    }
  }

  /// Rakip kaleye şut: kalenin boş köşesine (yerel bakışta üstte).
  void _shoot(int i, {required double err}) {
    // Başlama vuruşundan hemen sonra şut yok (önce top oyuna girsin).
    if (freeze > 0) return;
    final t = teamOf(i);
    final myX = lx(t, px[i]);
    // Savunanın uzağındaki köşe.
    var defX = 500.0;
    var bestD = 1e9;
    for (var k = 0; k < n; k++) {
      if (teamOf(k) == t) continue;
      final dd = _dist2(k);
      if (dd < bestD) {
        bestD = dd;
        defX = lx(t, px[k]);
      }
    }
    final aim = (defX > myX ? kMfGoalL + 35 : kMfGoalR - 35) + err;
    _kick(i, lx(t, aim), ly(t, kMfT - 40), kMfShot);
    if (t == 0) shots++;
  }

  void _pass(int i) {
    final t = teamOf(i);
    final mate = t * side + (i - t * side == 0 ? 1 : 0);
    _kick(i, px[mate] + fx[mate] * 40, py[mate] + fy[mate] * 40, math.min(22, 8 + math.sqrt(_d2(i, mate)) / 40));
  }

  /// Şut yolu açık mı: [i]'nin vuracağı köşeye giden yolda rakip yok.
  bool laneClear(int i) {
    final t = teamOf(i);
    final myX = lx(t, px[i]);
    var defX = 500.0;
    var bestD = 1e9;
    for (var k = 0; k < n; k++) {
      if (teamOf(k) == t) continue;
      final dd = _dist2(k);
      if (dd < bestD) {
        bestD = dd;
        defX = lx(t, px[k]);
      }
    }
    final ax = lx(t, defX > myX ? kMfGoalL + 35 : kMfGoalR - 35), ay = ly(t, kMfT - 40);
    for (var k = 0; k < n; k++) {
      if (teamOf(k) == t) continue;
      if (segDist(px[k], py[k], bx, by, ax, ay) < kMfPlayerR + kMfBallR + 6) return false;
    }
    return true;
  }

  static double segDist(double px, double py, double ax, double ay, double bx, double by) {
    final vx = bx - ax, vy = by - ay;
    final l2 = vx * vx + vy * vy;
    var t = l2 == 0 ? 0.0 : ((px - ax) * vx + (py - ay) * vy) / l2;
    t = clampD(t, 0, 1);
    final dx = px - (ax + vx * t), dy = py - (ay + vy * t);
    return math.sqrt(dx * dx + dy * dy);
  }

  double _d2(int a, int b) => (px[a] - px[b]) * (px[a] - px[b]) + (py[a] - py[b]) * (py[a] - py[b]);

  void _kick(int i, double tx, double ty, double power) {
    final dx = tx - bx, dy = ty - by;
    final dd = math.max(1.0, math.sqrt(dx * dx + dy * dy));
    bvx = dx / dd * power;
    bvy = dy / dd * power;
    owner = -1;
    lostBy = i;
    lostCd = 14;
    lastEvent = 1;
    if (teamOf(i) == 0) {
      kickAt = ticks;
    } else {
      rivalKickAt = ticks;
    }
  }

  /// Bilgisayar (üst takımın etkin oyuncusu). Zorlukla hızlanır, daha sık
  /// karar verir, şut yolunu daha iyi keser ve daha isabetli vurur.
  void _cpu() {
    final a = activeB;
    final sp = 5.2 + d * 0.42;
    if (owner == a) {
      final my = ly(1, py[a]);
      if (cpuThink-- <= 0) {
        cpuThink = 16 - d;
        // Yerel bakışta en yakın savunanın tersine kay.
        var defX = 500.0, bd = 1e9;
        for (var k = 0; k < side; k++) {
          final dd = _d2(k, a);
          if (dd < bd) {
            bd = dd;
            defX = lx(1, px[k]);
          }
        }
        final mxl = lx(1, px[a]);
        final dodge = (defX > mxl ? -1 : 1) * (90 + rng.nextDouble() * 120);
        cpuTx = clampD(mxl + dodge, kMfL + 90, kMfR - 90);
        cpuTy = my - 170;
      }
      final range = 560 + d * 22;
      if (my < range && laneClear(a) && rng.chance(0.05 + d * 0.012)) {
        _shoot(a, err: (rng.nextDouble() - 0.5) * (11 - d) * 22);
        return;
      }
      if (my < 330) {
        _shoot(a, err: (rng.nextDouble() - 0.5) * (11 - d) * 30);
        return;
      }
      if (side == 2 && !laneClear(a) && rng.chance(0.015 + d * 0.004)) {
        _pass(a);
        return;
      }
      _runTo(a, lx(1, cpuTx), ly(1, cpuTy), sp * 0.92);
      return;
    }
    final o = owner;
    if (o >= 0 && teamOf(o) == 0) {
      // Savunma: topu taşıyan ile kale arasına gir, yakınsa topa dal.
      const gx = 500.0, gy = kMfT;
      final dx = gx - px[o], dy = gy - py[o];
      final dist = math.max(1.0, math.sqrt(dx * dx + dy * dy));
      final close = _d2(a, o) < 120 * 120;
      if (py[a] > py[o] + 25 && !close) {
        // Geçildi: kale ağzına dön (kaleci gibi).
        _runTo(a, 500 + (px[o] - 500) * 0.3, kMfT + 55, sp * 1.05);
        return;
      }
      if (close && rng.chance(0.2 + d * 0.05)) {
        _runTo(a, bx, by, sp * 1.05);
      } else {
        final k = math.min(120.0, dist * 0.35);
        final err = (10 - d) * 10.0 * math.sin(ticks / 23.0);
        _runTo(a, px[o] + dx / dist * k + err, py[o] + dy / dist * k, sp);
      }
      return;
    }
    if (owner < 0 && bvy < -4) {
      // Kaleye giden top: yolunu kes (topun önündeki en yakın nokta).
      final tx = bx + bvx * 50, ty = by + bvy * 50;
      final t = _project(px[a], py[a], bx, by, tx, ty);
      _runTo(a, t.$1, t.$2, sp * (0.8 + d * 0.04));
      return;
    }
    // Serbest top: birkaç tik sonraki yerine koş.
    final lead = 4.0 + d;
    _runTo(a, bx + bvx * lead, by + bvy * lead, sp);
  }

  /// [px0,py0] noktasının a→b doğru parçası üzerindeki izdüşümü.
  static (double, double) _project(double px0, double py0, double ax, double ay, double bx, double by) {
    final vx = bx - ax, vy = by - ay;
    final l2 = vx * vx + vy * vy;
    var t = l2 == 0 ? 0.0 : ((px0 - ax) * vx + (py0 - ay) * vy) / l2;
    t = clampD(t, 0.05, 1);
    return (ax + vx * t, ay + vy * t);
  }

  /// Etkin olmayan oyuncular: top kendi yarı sahandaysa kaleyi koru,
  /// değilse boşa çıkıp pas bekle.
  void _support(int t) {
    if (side < 2) return;
    final a = t == 0 ? activeA : activeB;
    for (var i = t * side; i < (t + 1) * side; i++) {
      if (i == a) continue;
      final bly = ly(t, by), blx = lx(t, bx);
      double tx, ty;
      final ours = owner >= 0 && teamOf(owner) == t;
      if (ours) {
        tx = blx < 500 ? 700 : 300;
        ty = clampD(bly - 260, kMfT + 160, kMfB - 200);
      } else {
        // Kale ile top arasında.
        tx = 500 + (blx - 500) * 0.45;
        ty = clampD(math.max(bly + 220, 1180), kMfT + 300, kMfB - 70);
      }
      _runTo(i, lx(t, tx), ly(t, ty), t == 0 || _rival != null ? 8.5 : 5.5 + d * 0.35);
    }
  }

  /// Oyuncular üst üste binmez.
  void _collide() {
    for (var a = 0; a < n; a++) {
      for (var b = a + 1; b < n; b++) {
        final dx = px[b] - px[a], dy = py[b] - py[a];
        final dd = math.sqrt(dx * dx + dy * dy);
        const min = kMfPlayerR * 2;
        if (dd < min && dd > 0.01) {
          final push = (min - dd) / 2;
          px[a] -= dx / dd * push;
          py[a] -= dy / dd * push;
          px[b] += dx / dd * push;
          py[b] += dy / dd * push;
        }
      }
    }
  }

  void _ball() {
    if (owner >= 0) {
      // Top ayakta: oyuncunun baktığı yönde önünde.
      final o = owner;
      bx = px[o] + fx[o] * (kMfPlayerR + kMfBallR + 2);
      by = py[o] + fy[o] * (kMfPlayerR + kMfBallR + 2);
      bvx = bvy = 0;
      // Rakip değerse topu kapar.
      for (var k = 0; k < n; k++) {
        if (teamOf(k) == teamOf(o)) continue;
        final dx = px[k] - bx, dy = py[k] - by;
        // Değmek yetmez: her tikte bir kapma şansı (bilgisayar zorlukla artar).
        // Başlama vuruşunda karşı takım topa giremez.
        if (freeze > 0 && teamOf(k) != kickoffSide) continue;
        final chance = teamOf(k) == 0 || _rival != null ? 0.14 : 0.05 + d * 0.012;
        if (dx * dx + dy * dy < (kMfPlayerR + kMfBallR + 4) * (kMfPlayerR + kMfBallR + 4) && rng.chance(chance)) {
          owner = k;
          lostBy = o;
          lostCd = 30;
          lastEvent = 4;
          if (teamOf(k) == 0) tackles++;
          break;
        }
      }
      _clampBall();
      return;
    }
    bx += bvx;
    by += bvy;
    bvx *= kMfFriction;
    bvy *= kMfFriction;
    // Hızlı top oyuncuya çarpar: seker ve yavaşlar (şutu kesme).
    final sp2 = bvx * bvx + bvy * bvy;
    if (sp2 >= 20 * 20) {
      for (var k = 0; k < n; k++) {
        if (k == lostBy && lostCd > 0) continue;
        final dx = bx - px[k], dy = by - py[k];
        final dd = math.sqrt(dx * dx + dy * dy);
        if (dd < kMfPlayerR + kMfBallR && dd > 0.01) {
          final nx = dx / dd, ny = dy / dd;
          final dot = bvx * nx + bvy * ny;
          if (dot < 0) {
            bvx = (bvx - 2 * dot * nx) * 0.45;
            bvy = (bvy - 2 * dot * ny) * 0.45;
            bx = px[k] + nx * (kMfPlayerR + kMfBallR + 1);
            by = py[k] + ny * (kMfPlayerR + kMfBallR + 1);
            lastEvent = 5;
            if (teamOf(k) == 0 && teamOf(lostBy < 0 ? 0 : lostBy) == 1) tackles++;
          }
          break;
        }
      }
    }
    // Gol: kale ağzından çizgiyi geçti.
    if (by < kMfT + kMfBallR && bx > kMfGoalL && bx < kMfGoalR) {
      if (by < kMfT - 30) _goal(0);
      return;
    }
    if (by > kMfB - kMfBallR && bx > kMfGoalL && bx < kMfGoalR) {
      if (by > kMfB + 30) _goal(1);
      return;
    }
    // Duvarlar.
    if (bx < kMfL + kMfBallR) {
      bx = kMfL + kMfBallR;
      bvx = -bvx * 0.75;
      lastEvent = 5;
    } else if (bx > kMfR - kMfBallR) {
      bx = kMfR - kMfBallR;
      bvx = -bvx * 0.75;
      lastEvent = 5;
    }
    if (by < kMfT + kMfBallR) {
      by = kMfT + kMfBallR;
      bvy = -bvy * 0.75;
      lastEvent = 5;
    } else if (by > kMfB - kMfBallR) {
      by = kMfB - kMfBallR;
      bvy = -bvy * 0.75;
      lastEvent = 5;
    }
    // Topu al: yakındaki ve yavaşlamış top (yakın oyuncular sırayla, eşitlikte
    // topa en yakın olan).
    final speed2 = bvx * bvx + bvy * bvy;
    var best = -1;
    var bd = (kMfPlayerR + kMfBallR + 6) * (kMfPlayerR + kMfBallR + 6);
    for (var k = 0; k < n; k++) {
      if (k == lostBy && lostCd > 0) continue;
      if (freeze > 0 && teamOf(k) != kickoffSide) continue;
      final dd = _dist2(k);
      if (dd < bd && speed2 < 20 * 20) {
        bd = dd;
        best = k;
      }
    }
    if (best >= 0) {
      owner = best;
      final dx = bx - px[best], dy = by - py[best];
      final dd = math.max(1.0, math.sqrt(dx * dx + dy * dy));
      fx[best] = dx / dd;
      fy[best] = dy / dd;
    }
  }

  void _clampBall() {
    bx = clampD(bx, kMfL + kMfBallR, kMfR - kMfBallR);
    // Ayaktaki top kale ağzından içeri sürülebilir.
    final inMouth = bx > kMfGoalL && bx < kMfGoalR;
    if (inMouth && by < kMfT - 30) {
      _goal(0);
      return;
    }
    if (inMouth && by > kMfB + 30) {
      _goal(1);
      return;
    }
    by = clampD(by, kMfT + (inMouth ? -40 : kMfBallR), kMfB - (inMouth ? -40 : kMfBallR));
  }

  /// [team] gol attı.
  void _goal(int team) {
    owner = -1;
    bvx = bvy = 0;
    pause = 80;
    if (team == 0) {
      myGoals++;
      goals++;
      score += 200;
      lastEvent = 2;
      _say(1);
    } else {
      cpuGoals++;
      conceded++;
      lastEvent = 3;
      _say(2);
    }
    kickoffSide = 1 - team;
    if (matchMode) {
      if (myGoals >= level.goalsToWin) {
        matchesWon++;
        score += 500;
        _say(3);
        win();
      } else if (cpuGoals >= level.goalsToWin) {
        _say(4);
        shield = 0;
        hit();
      }
    } else if (team == 1 && !meta.zen) {
      shield = 0;
      hit();
    }
  }

  @override
  void onLifeLost() {
    if (matchMode) {
      myGoals = cpuGoals = 0;
    }
  }

  // ---- DuelSim ----
  @override
  set rivalInput(ArcadeInput? input) => _rival = input;

  @override
  void enableDuel() {
    duel = true;
    lives = 1;
  }

  @override
  int get duelWinner => won ? 0 : (dead ? 1 : -1);

  @override
  List<double> netState() => [
        ticks.toDouble(), bx, by, bvx, bvy, owner.toDouble(), lostBy.toDouble(), lostCd.toDouble(), //
        myGoals.toDouble(), cpuGoals.toDouble(), pause.toDouble(), kickoffSide.toDouble(),
        activeA.toDouble(), activeB.toDouble(), flash.toDouble(), flashTicks.toDouble(), lastEvent.toDouble(),
        score.toDouble(), won ? 1.0 : 0.0, dead ? 1.0 : 0.0, kickAt.toDouble(), rivalKickAt.toDouble(), freeze.toDouble(),
        for (var i = 0; i < 4; i++) ...[
          i < n ? px[i] : 0.0,
          i < n ? py[i] : 0.0,
          i < n ? fx[i] : 0.0,
          i < n ? fy[i] : 0.0,
        ],
      ];

  static const _base = 23;

  @override
  void applyNetState(List<double> s) {
    if (s.length < _base + 16) return;
    int k(int i) => s[i].round();
    ticks = k(0);
    bx = s[1];
    by = s[2];
    bvx = s[3];
    bvy = s[4];
    owner = k(5);
    lostBy = k(6);
    lostCd = k(7);
    myGoals = k(8);
    cpuGoals = k(9);
    pause = k(10);
    kickoffSide = k(11);
    activeA = k(12);
    activeB = k(13);
    flash = k(14);
    flashTicks = k(15);
    lastEvent = k(16);
    score = k(17);
    if (s[18] > 0.5 && !won) win();
    if (s[19] > 0.5 && !dead) {
      lives = 1;
      shield = 0;
      hit();
    }
    kickAt = k(20);
    rivalKickAt = k(21);
    freeze = k(22);
    for (var i = 0; i < n; i++) {
      px[i] = s[_base + i * 4];
      py[i] = s[_base + i * 4 + 1];
      fx[i] = s[_base + i * 4 + 2];
      fy[i] = s[_base + i * 4 + 3];
    }
  }

  @override
  List<double> lerpNet(List<double> a, List<double> b, double f) =>
      lerpAt(a, b, f, [1, 2, for (var i = 0; i < n; i++) ...[_base + i * 4, _base + i * 4 + 1]]);

  int _swap(int i) => i < 0 ? i : (i < side ? i + side : i - side);

  @override
  void mirrorView() {
    bx = kWorldW - bx;
    by = kWorldH - by;
    bvx = -bvx;
    bvy = -bvy;
    owner = _swap(owner);
    lostBy = _swap(lostBy);
    final nx = List<double>.filled(n, 0), ny = List<double>.filled(n, 0), nfx = List<double>.filled(n, 0), nfy = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      final j = _swap(i);
      nx[j] = kWorldW - px[i];
      ny[j] = kWorldH - py[i];
      nfx[j] = -fx[i];
      nfy[j] = -fy[i];
    }
    for (var i = 0; i < n; i++) {
      px[i] = nx[i];
      py[i] = ny[i];
      fx[i] = nfx[i];
      fy[i] = nfy[i];
    }
    final a = activeA;
    activeA = _swap(activeB);
    activeB = _swap(a);
    final g = myGoals;
    myGoals = cpuGoals;
    cpuGoals = g;
    kickoffSide = 1 - kickoffSide;
    final ka = kickAt;
    kickAt = rivalKickAt;
    rivalKickAt = ka;
    if (lastEvent == 2) {
      lastEvent = 3;
    } else if (lastEvent == 3) {
      lastEvent = 2;
    }
    const swap = {1: 2, 2: 1, 3: 4, 4: 3};
    flash = swap[flash] ?? flash;
  }

  @override
  bool useBooster() {
    if (over) return false;
    shield = 300;
    return true;
  }

  @override
  double get progress => matchMode ? (myGoals / level.goalsToWin).clamp(0.0, 1.0) : 0;

  @override
  String get goalText => matchMode ? '$myGoals - $cpuGoals' : '$goals';

  @override
  Map<String, int> get stats => {
        'goals': goals,
        'matches_won': matchesWon,
        'tackles': tackles,
        'shots': shots,
      };

  @override
  int get stars {
    if (!won) return 0;
    if (conceded == 0) return 3;
    return conceded * 2 < level.goalsToWin ? 2 : 1;
  }
}

/// Bot (alt takım): topa koşar; top ayağındayken boş tarafa sürer, kaleye
/// yaklaşınca köşeye vurur; 2'ye 2'de önü kapanınca pas verir.
ArcadeInput mahalleBot(ArcadeSim sim) {
  final s = sim as MahalleSim;
  if (s.pause > 0) return const ArcadeInput(down: true, x: 500, y: 1150);
  final a = s.activeA;
  ArcadeInput go(double x, double y, {bool tap = false, int swipe = -1}) => ArcadeInput(
        down: true,
        x: clampD(x, 0, kWorldW).roundToDouble(),
        y: clampD(y + kMfFingerLift, 0, kWorldH).roundToDouble(),
        tap: tap,
        swipe: swipe,
      );
  if (s.owner == a) {
    // En yakın savunanın tersine kay.
    var defX = 500.0, defY = 0.0, bd = 1e9;
    for (var k = s.side; k < s.n; k++) {
      final dd = (s.px[k] - s.px[a]) * (s.px[k] - s.px[a]) + (s.py[k] - s.py[a]) * (s.py[k] - s.py[a]);
      if (dd < bd) {
        bd = dd;
        defX = s.px[k];
        defY = s.py[k];
      }
    }
    final ahead = defY < s.py[a] && (defX - s.px[a]).abs() < 90 && s.py[a] - defY < 200;
    if ((s.py[a] < 700 && s.laneClear(a)) || s.py[a] < 380) return go(s.px[a], s.py[a], swipe: 0);
    if (s.side == 2 && ahead && s.ticks % 25 == 0) return go(s.px[a], s.py[a], tap: true);
    final tx = defX > s.px[a] ? s.px[a] - 160 : s.px[a] + 160;
    return go(clampD(tx, kMfL + 90, kMfR - 90), s.py[a] - 160);
  }
  // Topa: önüne geç (top rakipteyse kale tarafından yaklaş).
  final lead = 6.0;
  var tx = s.bx + s.bvx * lead, ty = s.by + s.bvy * lead;
  if (s.owner >= s.side) ty += 18;
  return go(tx, ty);
}
