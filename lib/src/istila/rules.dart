import 'package:studio_core/core/arcade.dart';
import 'package:studio_core/core/level_plan.dart';
import 'package:studio_core/core/missions.dart';
import 'package:studio_core/core/stats.dart';
import '../kit/kit.dart' show GentleBuild;
import 'invaders_engine.dart';

class InvadersRules extends ArcadeRules<InvadersLevel> with GentleBuild<InvadersLevel> {
  @override
  final String gameId;
  InvadersRules(this.gameId);

  @override
  int get levelCount => 100000;

  @override
  List<String> get optionalMechanics => const ['armored', 'divers', 'ufo', 'boss', 'no_shields'];

  @override
  List<GameStat> get gameStats => const [
        GameStat('aliens_destroyed', 'Yok edilen uzaylı', 'Aliens destroyed', scale: 200),
        GameStat('waves_cleared', 'Temizlenen dalga', 'Waves cleared', scale: 10),
        GameStat('ufos', 'Bonus UFO', 'UFOs', scale: 3),
      ];

  @override
  List<MissionTemplate> get missionTemplates => const [
        MissionTemplate('aliens_destroyed', 'aliens_destroyed', [66, 133, 200]),
        MissionTemplate('waves_cleared', 'waves_cleared', [3, 6, 10]),
      ];

  @override
  InvadersLevel generate(LevelSpec spec) => generateInvadersLevel(spec);

  @override
  ArcadeMeta metaOf(InvadersLevel l) => l.meta;

  @override
  ArcadeSim createSim(InvadersLevel l) => InvadersSim(l);

  @override
  ArcadeInput bot(ArcadeSim sim) => invadersBot(sim);
}

