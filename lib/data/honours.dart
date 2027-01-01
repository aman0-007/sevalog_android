import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'models.dart';

enum MedalShape { flower, hexagon, shield, star, circle, cushion }

/// A badge. The server decides who has earned it, by this exact name (table "badges").
class Honour {
  const Honour(this.name, this.reason, this.icon, this.shape, this.color, this.inner, {this.hours, this.activities});

  final String name, reason;
  final IconData icon;
  final MedalShape shape;
  final Color color, inner;

  /// What is needed, for badges that count everything a volunteer does.
  final double? hours;
  final int? activities;

  /// 0 to 1, or null when the app cannot know it.
  double? progress(Impact impact) => hours != null
      ? (impact.hours / hours!).clamp(0, 1)
      : activities != null
      ? (impact.activities / activities!).clamp(0, 1)
      : null;

  String? remaining(Impact impact) {
    if (hours case final goal? when impact.hours < goal) return '${hoursText(goal - impact.hours)} hours to go';
    if (activities case final goal? when impact.activities < goal) {
      final left = goal - impact.activities;
      return left == 1 ? '1 activity to go' : '$left activities to go';
    }
    return null;
  }
}

const honours = [
  Honour(
    'The First Brick',
    'You finished your very first activity.',
    Icons.foundation_rounded,
    MedalShape.hexagon,
    Brand.red,
    Brand.peach,
    activities: 1,
  ),
  Honour(
    'Consistent Contributor',
    'You finished 10 activities.',
    Icons.repeat_rounded,
    MedalShape.circle,
    Brand.blue,
    Brand.sky,
    activities: 10,
  ),
  Honour(
    'Relentless Seva',
    'You finished 25 activities.',
    Icons.local_fire_department_rounded,
    MedalShape.star,
    Brand.orange,
    Brand.sand,
    activities: 25,
  ),
  Honour(
    'Halfway There!',
    'You gave 30 hours. That is half of the college requirement.',
    Icons.hourglass_bottom_rounded,
    MedalShape.cushion,
    Brand.green,
    Brand.mint,
    hours: 30,
  ),
  Honour(
    'The Finisher',
    'You gave 60 hours and completed the programme.',
    Icons.flag_rounded,
    MedalShape.shield,
    Brand.blue,
    Brand.sand,
    hours: 60,
  ),
  Honour(
    'The Extra Mile',
    'You gave 75 hours, 15 more than anybody asked for.',
    Icons.rocket_launch_rounded,
    MedalShape.flower,
    Brand.red,
    Brand.sky,
    hours: 75,
  ),
  Honour('Century Club', 'You gave 100 hours.', Icons.emoji_events_rounded, MedalShape.star, Brand.yellow, Colors.white, hours: 100),
  Honour('SME Buddy', '10 hours of teaching and mentoring.', Icons.menu_book_rounded, MedalShape.circle, Brand.green, Brand.sand),
  Honour('Mindful Mentor', '20 hours of teaching and mentoring.', Icons.psychology_rounded, MedalShape.flower, Brand.green, Brand.mint),
  Honour('Knowledge Weaver', '25 hours of teaching and mentoring.', Icons.auto_stories_rounded, MedalShape.shield, Brand.green, Brand.pink),
  Honour('SME Champion', '10 teaching sessions.', Icons.groups_rounded, MedalShape.star, Brand.green, Colors.white),
  Honour('Digital Builder', '10 hours of building software.', Icons.code_rounded, MedalShape.cushion, Brand.blue, Brand.mint),
  Honour('System Architect', '25 hours of building software.', Icons.memory_rounded, MedalShape.hexagon, Brand.blue, Brand.sky),
  Honour('Code Ninja', '40 hours of building software.', Icons.terminal_rounded, MedalShape.star, Brand.blue, Brand.yellow),
  Honour('Mural Maestro', '10 hours of wall painting.', Icons.format_paint_rounded, MedalShape.flower, Brand.pink, Colors.white),
  Honour('Street Picasso', '20 hours of wall painting.', Icons.palette_rounded, MedalShape.shield, Brand.red, Brand.pink),
  Honour('Lens Master', 'Took the pictures at 3 events.', Icons.photo_camera_rounded, MedalShape.circle, Brand.orange, Brand.sky),
  Honour('Creative Artisan', '5 pieces of design or writing.', Icons.brush_rounded, MedalShape.cushion, Brand.pink, Brand.sand),
  Honour('Digital Megaphone', '10 pieces of design or writing.', Icons.campaign_rounded, MedalShape.hexagon, Brand.orange, Brand.peach),
  Honour('Core Coordinator', 'Planned and ran 5 activities.', Icons.checklist_rounded, MedalShape.circle, Brand.yellow, Brand.sky),
  Honour('Master Organizer', 'Planned and ran 15 activities.', Icons.layers_rounded, MedalShape.shield, Brand.yellow, Brand.mint),
];

/// Every badge, and any that the server has and this version of the app does not know yet.
List<Honour> allHonours(Impact impact) => [
  ...honours,
  for (final name in impact.badges.keys)
    if (!honours.any((h) => h.name == name))
      Honour(name, 'You earned this for your service.', Icons.favorite_rounded, MedalShape.flower, Brand.blue, Brand.sky),
];

/// What the friend wears at each rank.
enum Wear { nothing, rosette, lamp, heart, flame, crown, diamond }

/// The ranks of the server (table "ranks"). They are found by the hours, never by the name.
class Rank {
  const Rank(this.name, this.fromHours, this.wear, this.color);
  final String name;
  final double fromHours;
  final Wear wear;
  final Color color;

  static int indexFor(double hours) => ranks.lastIndexWhere((r) => hours >= r.fromHours).clamp(0, ranks.length - 1);
}

const ranks = [
  Rank('New Friend', 0, Wear.nothing, Brand.blue),
  Rank('Helping Hand', 15, Wear.rosette, Brand.red),
  Rank('Steady Light', 30, Wear.lamp, Brand.green),
  Rank('Warm Heart', 45, Wear.heart, Brand.pink),
  Rank('Torchbearer', 60, Wear.flame, Brand.yellow),
  Rank('Community Pillar', 80, Wear.crown, Brand.blue),
  Rank('Living Example', 100, Wear.diamond, Brand.red),
];
