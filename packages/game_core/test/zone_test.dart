import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

void main() {
  group('ZoneEntity', () {
    test('stores id and attributes', () {
      const entity = ZoneEntity(
        id: 'entity-1',
        attributes: {'label': 'Birmingham'},
      );

      expect(entity.id, 'entity-1');
      expect(entity.attributes['label'], 'Birmingham');
    });

    test('copyWith replaces attributes', () {
      const entity = ZoneEntity(id: 'entity-1', attributes: {'count': 1});
      final updated = entity.copyWith(attributes: {'count': 2});

      expect(updated.id, 'entity-1');
      expect(updated.attributes['count'], 2);
    });
  });

  group('Zone', () {
    test('stores id, entities, and attributes', () {
      const zone = Zone(
        id: 'map',
        entities: [ZoneEntity(id: 'city-1', attributes: {})],
        attributes: {'kind': 'board'},
      );

      expect(zone.id, 'map');
      expect(zone.entities, hasLength(1));
      expect(zone.attributes['kind'], 'board');
    });

    test('entityById finds a matching entity', () {
      const zone = Zone(
        id: 'map',
        entities: [
          ZoneEntity(id: 'city-1', attributes: {}),
          ZoneEntity(id: 'city-2', attributes: {}),
        ],
        attributes: {},
      );

      expect(zone.entityById('city-2')?.id, 'city-2');
    });

    test('entityById returns null when missing', () {
      const zone = Zone(id: 'map', entities: [], attributes: {});

      expect(zone.entityById('missing'), isNull);
    });

    test('replaceEntity swaps a matching entity by id', () {
      const zone = Zone(
        id: 'map',
        entities: [
          ZoneEntity(id: 'city-1', attributes: {'money': 1})
        ],
        attributes: {},
      );

      final updated = zone.replaceEntity(
          const ZoneEntity(id: 'city-1', attributes: {'money': 2}));

      expect(updated.entityById('city-1')?.attributes['money'], 2);
    });
  });
}
