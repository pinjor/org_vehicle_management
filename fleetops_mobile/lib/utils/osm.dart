import 'package:latlong2/latlong.dart';

import 'json_num.dart';

export 'json_num.dart' show parseCoord, parseNum, parseInt, parseIntOr;

/// Same defaults as web `osm.ts`.
const LatLng osmDhaka = LatLng(23.8103, 90.4125);

/// OSM.fr tiles (web uses these — not tile.openstreetmap.org).
const String osmTileUrl = 'https://{s}.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png';
const List<String> osmSubdomains = ['a', 'b', 'c'];

class NominatimPlace {
  NominatimPlace({
    required this.displayName,
    required this.lat,
    required this.lng,
  });

  final String displayName;
  final double lat;
  final double lng;

  String get shortName {
    final first = displayName.split(',').first.trim();
    return first.isEmpty ? displayName : first;
  }

  factory NominatimPlace.fromJson(Map<String, dynamic> j) => NominatimPlace(
        displayName: (j['display_name'] as String?) ?? '',
        lat: parseCoord(j['lat']) ?? 0,
        lng: parseCoord(j['lon']) ?? 0,
      );
}

class RouteStop {
  RouteStop({
    this.name = '',
    this.address = '',
    this.lat,
    this.lng,
    this.pointType = 'stop',
  });

  String name;
  String address;
  double? lat;
  double? lng;
  String pointType;

  bool get hasCoords => lat != null && lng != null;

  Map<String, dynamic> toPointJson() => {
        'name': name.trim().isEmpty ? address.trim() : name.trim(),
        'address': address.trim().isEmpty ? name.trim() : address.trim(),
        'latitude': lat,
        'longitude': lng,
        'point_type': pointType,
      };
}
