import 'quest_model.dart';

/// One step of a building quest template. The [event] key matches the game
/// event recorded when the player does the real activity, e.g.
/// `venue.school.attend_class` or `activity.cook_dinner`.
class QuestTemplateObjective {
  const QuestTemplateObjective({
    required this.id,
    required this.event,
    required this.text,
    this.count = 1,
  });

  final String id;
  final String event;
  final String text;
  final int count;

  factory QuestTemplateObjective.fromJson(Map<String, dynamic> json) =>
      QuestTemplateObjective(
        id: json['id'] as String? ?? 'o1',
        event: json['event'] as String? ?? '',
        text: json['text'] as String? ?? '',
        count: (json['count'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'event': event,
    'text': text,
    if (count != 1) 'count': count,
  };
}

/// A mission from the per-building quest pool (stored as JSON in
/// `assets/data/quests/buildings/<building>.json`). The daily quest board
/// turns a template into a live [QuestModel].
class QuestTemplate {
  const QuestTemplate({
    required this.id,
    required this.buildingId,
    required this.tier,
    required this.title,
    required this.description,
    required this.objectives,
    this.money = 0,
    this.relationship = 0,
    this.requiresCompleted = 0,
  });

  final String id;
  final String buildingId;

  /// `easy`, `medium` or `hard`.
  final String tier;
  final String title;
  final String description;
  final List<QuestTemplateObjective> objectives;
  final int money;
  final int relationship;

  /// Completed quests needed before this quest becomes available (hard quests
  /// use this to keep the first days simple).
  final int requiresCompleted;

  QuestModel toQuestModel({QuestStatus? status}) => QuestModel(
    id: id,
    title: title,
    description: description,
    npcId: '',
    objectives: [
      for (final o in objectives)
        QuestObjective(
          id: o.id,
          description: o.text,
          event: o.event,
          count: o.count,
        ),
    ],
    rewardMoney: money,
    rewardRelationship: relationship,
    status: status ?? QuestStatus.available,
    buildingId: buildingId,
    tier: tier,
    requiresCompleted: requiresCompleted,
  );

  factory QuestTemplate.fromJson(
    Map<String, dynamic> json, {
    String? buildingId,
  }) => QuestTemplate(
    id: json['id'] as String,
    buildingId: json['building'] as String? ?? buildingId ?? '',
    tier: json['tier'] as String? ?? 'easy',
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    objectives: ((json['objectives'] as List?) ?? [])
        .map(
          (e) =>
              QuestTemplateObjective.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
    money: (json['money'] as num?)?.toInt() ?? 0,
    relationship: (json['relationship'] as num?)?.toInt() ?? 0,
    requiresCompleted: (json['requiresCompleted'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'building': buildingId,
    'tier': tier,
    'title': title,
    'description': description,
    'objectives': objectives.map((o) => o.toJson()).toList(),
    'money': money,
    if (relationship != 0) 'relationship': relationship,
    if (requiresCompleted != 0) 'requiresCompleted': requiresCompleted,
  };
}
