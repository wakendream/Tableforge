/// A single addressable item inside a [Zone]. Framework-agnostic: all
/// game-specific fields live in [attributes].
class ZoneEntity {
  const ZoneEntity({
    required this.id,
    required this.attributes,
  });

  final String id;
  final Map<String, Object?> attributes;

  ZoneEntity copyWith({Map<String, Object?>? attributes}) {
    return ZoneEntity(
      id: id,
      attributes: attributes ?? this.attributes,
    );
  }
}

/// A generic named region of game state (a map, a deck, a market, a
/// player's hand). The engine never inspects the contents of a zone; only
/// specific games interpret [entities] and [attributes].
class Zone {
  const Zone({
    required this.id,
    required this.entities,
    required this.attributes,
  });

  final String id;
  final List<ZoneEntity> entities;
  final Map<String, Object?> attributes;

  ZoneEntity? entityById(String entityId) {
    for (final entity in entities) {
      if (entity.id == entityId) {
        return entity;
      }
    }
    return null;
  }

  Zone replaceEntity(ZoneEntity updatedEntity) {
    return Zone(
      id: id,
      entities: [
        for (final entity in entities)
          if (entity.id == updatedEntity.id) updatedEntity else entity,
      ],
      attributes: attributes,
    );
  }

  Zone copyWith({
    List<ZoneEntity>? entities,
    Map<String, Object?>? attributes,
  }) {
    return Zone(
      id: id,
      entities: entities ?? this.entities,
      attributes: attributes ?? this.attributes,
    );
  }
}
