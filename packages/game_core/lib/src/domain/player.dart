import 'enums.dart';

class PlayerState {
  const PlayerState({
    required this.id,
    required this.name,
    required this.kind,
    required this.money,
    required this.income,
    required this.score,
  });

  final String id;
  final String name;
  final PlayerKind kind;
  final int money;
  final int income;
  final int score;

  PlayerState copyWith({
    String? id,
    String? name,
    PlayerKind? kind,
    int? money,
    int? income,
    int? score,
  }) {
    return PlayerState(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      money: money ?? this.money,
      income: income ?? this.income,
      score: score ?? this.score,
    );
  }
}
