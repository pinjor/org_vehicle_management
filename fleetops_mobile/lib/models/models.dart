import '../utils/json_num.dart';

class SessionUser {
  SessionUser({
    required this.id,
    required this.fullName,
    required this.roles,
    this.phone,
    this.email,
    this.driverId,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? email;
  final List<String> roles;
  final String? driverId;

  bool get isDriver => roles.contains('driver') && !isDispatcher;
  bool get isEmployee => roles.contains('employee') || (!isDriver && !isDispatcher);
  bool get isDispatcher =>
      roles.any((r) => {'transport_admin', 'fleet_manager', 'system_admin'}.contains(r));

  factory SessionUser.fromJson(Map<String, dynamic> j) => SessionUser(
        id: j['id'] as String,
        fullName: (j['full_name'] as String?) ?? '',
        phone: j['phone'] as String?,
        email: j['email'] as String?,
        roles: (j['roles'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        driverId: j['driverId'] as String?,
      );
}

class RoutePoint {
  RoutePoint({
    required this.name,
    required this.pointType,
    required this.sequence,
    this.address,
    this.latitude,
    this.longitude,
  });

  final String name;
  final String pointType;
  final int sequence;
  final String? address;
  final double? latitude;
  final double? longitude;

  factory RoutePoint.fromJson(Map<String, dynamic> j) => RoutePoint(
        name: (j['name'] as String?) ?? '',
        pointType: (j['point_type'] as String?) ?? 'stop',
        sequence: parseIntOr(j['sequence']),
        address: j['address'] as String?,
        latitude: parseCoord(j['latitude']),
        longitude: parseCoord(j['longitude']),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'point_type': pointType,
        'sequence': sequence,
        if (address != null) 'address': address,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      };
}

class RequestRow {
  RequestRow({
    required this.id,
    required this.reference,
    required this.status,
    required this.pickupAt,
    required this.passengerCount,
    this.purpose,
    this.requesterName,
    this.requesterPhone,
    this.drivers,
    this.vehicles,
    this.routePoints = const [],
  });

  final String id;
  final String reference;
  final String status;
  final String pickupAt;
  final int passengerCount;
  final String? purpose;
  final String? requesterName;
  final String? requesterPhone;
  final Map<String, dynamic>? drivers;
  final Map<String, dynamic>? vehicles;
  final List<Map<String, dynamic>> routePoints;

  factory RequestRow.fromJson(Map<String, dynamic> j) => RequestRow(
        id: j['id'] as String,
        reference: (j['reference'] as String?) ?? '',
        status: (j['status'] as String?) ?? '',
        pickupAt: (j['pickup_at'] as String?) ?? '',
        passengerCount: parseIntOr(j['passenger_count'], 1),
        purpose: j['purpose'] as String?,
        requesterName: j['requester_name'] as String?,
        requesterPhone: j['requester_phone'] as String?,
        drivers: j['drivers'] is Map ? Map<String, dynamic>.from(j['drivers'] as Map) : null,
        vehicles: j['vehicles'] is Map ? Map<String, dynamic>.from(j['vehicles'] as Map) : null,
        routePoints: (j['request_route_points'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            const [],
      );
}

class TripRecord {
  TripRecord({
    required this.id,
    required this.reference,
    required this.status,
    required this.createdAt,
    this.requestId,
    this.vehicleId,
    this.driverId,
    this.currentStopIndex = 0,
    this.vehicles,
    this.vehicleRequests,
  });

  final String id;
  final String reference;
  final String status;
  final String createdAt;
  final String? requestId;
  final String? vehicleId;
  final String? driverId;
  final int currentStopIndex;
  final Map<String, dynamic>? vehicles;
  final Map<String, dynamic>? vehicleRequests;

  factory TripRecord.fromJson(Map<String, dynamic> j) => TripRecord(
        id: j['id'] as String,
        reference: (j['reference'] as String?) ?? '',
        status: (j['status'] as String?) ?? '',
        createdAt: (j['created_at'] as String?) ?? '',
        requestId: j['request_id'] as String?,
        vehicleId: j['vehicle_id'] as String?,
        driverId: j['driver_id'] as String?,
        currentStopIndex: parseIntOr(j['current_stop_index']),
        vehicles: j['vehicles'] is Map ? Map<String, dynamic>.from(j['vehicles'] as Map) : null,
        vehicleRequests: j['vehicle_requests'] is Map
            ? Map<String, dynamic>.from(j['vehicle_requests'] as Map)
            : null,
      );

  List<Map<String, dynamic>> get routePoints {
    final raw = vehicleRequests?['request_route_points'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  String? get pickupAt => vehicleRequests?['pickup_at'] as String?;
  int? get passengerCount => parseInt(vehicleRequests?['passenger_count']);
  String? get requesterName => vehicleRequests?['requester_name'] as String?;
  String? get requesterPhone => vehicleRequests?['requester_phone'] as String?;
}
