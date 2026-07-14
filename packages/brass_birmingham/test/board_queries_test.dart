import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:test/test.dart';

void main() {
  test('seedMapZone contains three cities and two links', () {
    final zone = BoardData.seedMapZone();

    expect(zone.id, 'map');
    expect(zone.entities, hasLength(3));
    expect(BoardQueries.links(zone), hasLength(2));
  });

  test('cityName reads the city display name', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;

    expect(BoardQueries.cityName(birmingham), 'Birmingham');
  });

  test('cityPosition reads normalized x/y', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;

    expect(BoardQueries.cityPosition(birmingham), (x: 0.50, y: 0.52));
  });

  test('citySlots reads typed slot data', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;
    final slots = BoardQueries.citySlots(birmingham);

    expect(slots, hasLength(2));
    expect(slots.first.id, 'birmingham-slot-1');
    expect(
      slots.first.allowedIndustries,
      containsAll([IndustryType.manufacturer, IndustryType.ironWorks]),
    );
    expect(slots.first.occupyingPlayerId, isNull);
    expect(slots.first.industryType, isNull);
  });

  test('SlotData.isEmpty is true when unoccupied', () {
    final zone = BoardData.seedMapZone();
    final birmingham = zone.entityById('birmingham')!;
    final slot = BoardQueries.citySlots(birmingham).first;

    expect(slot.isEmpty, isTrue);
  });

  test('linkOwner is null for an unbuilt link, set after building', () {
    final zone = BoardData.seedMapZone();

    expect(BoardQueries.linkOwner(zone, 'birmingham-wolverhampton'), isNull);
  });

  test('linkOwner is null for an unknown link id', () {
    final zone = BoardData.seedMapZone();

    expect(BoardQueries.linkOwner(zone, 'missing'), isNull);
  });
}
