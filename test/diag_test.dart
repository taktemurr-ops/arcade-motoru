// Tanı: zorluk 1..10 için botun bölüm doğrulama oranı (yalnız shots işinde).
@Tags(['shots'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:arcade_motoru/ayinis.dart' as ayinis;
import 'package:arcade_motoru/kaya.dart' as kaya;
import 'package:arcade_motoru/mermi.dart' as mermi;
import 'package:arcade_motoru/istila.dart' as istila;
import 'package:arcade_motoru/kazi.dart' as kazi;
import 'package:studio_core/core/arcade.dart';
import 'package:studio_core/core/level_plan.dart';
import 'package:studio_core/core/rng.dart';

void main() {
  final all = <(String, ArcadeRules Function())>[
    ('ayinis', () => ayinis.landerRules('oyun-ay-a-inis')),
    ('kaya', () => kaya.boulderRules('oyun-kaya-dusmesi')),
    ('mermi', () => mermi.hellRules('oyun-mermi-yagmuru')),
    ('istila', () => istila.InvadersRules('oyun-uzay-istilacilari')),
    ('kazi', () => kazi.digRules('oyun-kazi-kazi')),
  ];
  final only = Platform.environment['DIAG_ONLY'] ?? '';
  for (final (name, make) in all) {
    if (only.isNotEmpty && !only.split(',').contains(name)) continue;
    test('tanı $name', timeout: const Timeout(Duration(minutes: 30)), () {
      final r = make();
      final planner = LevelPlanner(gameId: r.gameId, optionalMechanics: r.optionalMechanics);
      for (var d = 1; d <= 10; d++) {
        var ok = 0;
        final reasons = <String, int>{};
        for (var k = 0; k < 12; k++) {
          final spec = planner.spec(50000 + k).copyWith(difficulty: d, seed: mixSeed([d, k, 777]));
          final p = r.generate(spec);
          final v = r.validate(p, spec);
          if (v.ok) {
            ok++;
          } else {
            final key = v.reason.replaceAll(RegExp(r'[0-9]+'), '#');
            reasons[key] = (reasons[key] ?? 0) + 1;
          }
        }
        // ignore: avoid_print
        print('TANI|$name|d=$d|ok=$ok/12|${reasons.entries.map((e) => '${e.key} x${e.value}').join('; ')}');
      }
    });
  }
}
