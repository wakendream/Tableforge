import 'package:collection/collection.dart';
import 'package:game_core/game_core.dart';

import '../industry_type.dart';

/// Typed view over one city's industry slot data. Backed by a plain
/// `Map<String, Object?>` inside a [ZoneEntity]'s `attributes['slots']`.
class SlotData {
  const SlotData({
    required this.id,
    required this.allowedIndustries,
    required this.occupyingPlayerId,
    required this.industryType,
  });

  final String id;
  final List<IndustryType> allowedIndustries;
  final String? occupyingPlayerId;
  final IndustryType? industryType;

  bool get isEmpty => occupyingPlayerId == null;

  static SlotData fromAttributes(Map<String, Object?> attributes) {
    return SlotData(
      id: attributes['id']! as String,
      allowedIndustries:
          (attributes['allowedIndustries']! as List).cast<IndustryType>(),
      occupyingPlayerId: attributes['occupyingPlayerId'] as String?,
      industryType: attributes['industryType'] as IndustryType?,
    );
  }

  Map<String, Object?> toAttributes() {
    return {
      'id': id,
      'allowedIndustries': allowedIndustries,
      'occupyingPlayerId': occupyingPlayerId,
      'industryType': industryType,
    };
  }

  SlotData copyWith({
    String? occupyingPlayerId,
    IndustryType? industryType,
  }) {
    return SlotData(
      id: id,
      allowedIndustries: allowedIndustries,
      occupyingPlayerId: occupyingPlayerId ?? this.occupyingPlayerId,
      industryType: industryType ?? this.industryType,
    );
  }

  SlotData clearOccupant() {
    return SlotData(
      id: id,
      allowedIndustries: allowedIndustries,
      occupyingPlayerId: null,
      industryType: null,
    );
  }
}

/// A rail/canal link between two cities on the `'map'` [Zone].
class LinkData {
  const LinkData({
    required this.id,
    required this.fromCityId,
    required this.toCityId,
    required this.builtByPlayerId,
  });

  final String id;
  final String fromCityId;
  final String toCityId;
  final String? builtByPlayerId;

  static LinkData fromAttributes(Map<String, Object?> attributes) {
    return LinkData(
      id: attributes['id']! as String,
      fromCityId: attributes['fromCityId']! as String,
      toCityId: attributes['toCityId']! as String,
      builtByPlayerId: attributes['builtByPlayerId'] as String?,
    );
  }

  Map<String, Object?> toAttributes() {
    return {
      'id': id,
      'fromCityId': fromCityId,
      'toCityId': toCityId,
      'builtByPlayerId': builtByPlayerId,
    };
  }

  LinkData copyWith({String? builtByPlayerId}) {
    return LinkData(
      id: id,
      fromCityId: fromCityId,
      toCityId: toCityId,
      builtByPlayerId: builtByPlayerId ?? this.builtByPlayerId,
    );
  }
}

/// Typed read/write helpers over the `'map'` [Zone] and its city
/// [ZoneEntity]s. This is the only place in `brass_birmingham` that knows
/// the raw attribute-map shape defined in [BoardData].
class BoardQueries {
  const BoardQueries._();

  static String cityName(ZoneEntity city) => city.attributes['name']! as String;

  static ({double x, double y}) cityPosition(ZoneEntity city) {
    return (
      x: city.attributes['x']! as double,
      y: city.attributes['y']! as double,
    );
  }

  static List<SlotData> citySlots(ZoneEntity city) {
    final rawSlots =
        (city.attributes['slots']! as List).cast<Map<String, Object?>>();
    return rawSlots.map(SlotData.fromAttributes).toList();
  }

  static ZoneEntity withSlots(ZoneEntity city, List<SlotData> slots) {
    return city.copyWith(
      attributes: {
        ...city.attributes,
        'slots': slots.map((slot) => slot.toAttributes()).toList(),
      },
    );
  }

  static List<LinkData> links(Zone mapZone) {
    final rawLinks =
        (mapZone.attributes['links']! as List).cast<Map<String, Object?>>();
    return rawLinks.map(LinkData.fromAttributes).toList();
  }

  static String? linkOwner(Zone mapZone, String linkId) {
    final link = links(mapZone).firstWhereOrNull((link) => link.id == linkId);
    return link?.builtByPlayerId;
  }

  static Zone withLinks(Zone mapZone, List<LinkData> updatedLinks) {
    return mapZone.copyWith(
      attributes: {
        ...mapZone.attributes,
        'links': updatedLinks.map((link) => link.toAttributes()).toList(),
      },
    );
  }
}
