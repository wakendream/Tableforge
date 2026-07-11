/// A generic player. `kind` is an opaque string (e.g. `'human'`,
/// `'automa'`, `'remote'`) - the engine never branches on its value.
/// All game-specific fields (money, hand, score, ...) live in [attributes].
class PlayerState {
  const PlayerState({
    required this.id,
    required this.name,
    required this.kind,
    required this.attributes,
  });

  final String id;
  final String name;
  final String kind;
  final Map<String, Object?> attributes;

  PlayerState copyWith({
    String? name,
    String? kind,
    Map<String, Object?>? attributes,
  }) {
    return PlayerState(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      attributes: attributes ?? this.attributes,
    );
  }
}
