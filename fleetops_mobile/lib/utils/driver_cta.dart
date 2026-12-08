enum DriverCtaKind { accept, start, end }

class DriverCta {
  const DriverCta({required this.action, required this.kind, required this.label});
  final String action;
  final DriverCtaKind kind;
  final String label;
}

/// Assigned / confirmed — waiting for Accept or Start ride (web `isDriverPendingTrip`).
bool isDriverPendingTrip(String status) =>
    status == 'driver_assigned' || status == 'driver_confirmed';

DriverCta? simplifiedDriverCta(String status) {
  if (status == 'driver_assigned') {
    return const DriverCta(action: 'confirm', kind: DriverCtaKind.accept, label: 'Accept');
  }
  if (const {
    'driver_confirmed',
    'heading_to_pickup',
    'arrived_pickup',
    'passenger_picked_up',
  }.contains(status)) {
    return const DriverCta(action: 'start_ride', kind: DriverCtaKind.start, label: 'Start ride');
  }
  if (const {
    'in_transit',
    'stop_reached',
    'destination_reached',
    'passenger_dropped',
    'return_pending',
    'return_in_transit',
  }.contains(status)) {
    return const DriverCta(action: 'end_ride', kind: DriverCtaKind.end, label: 'End ride');
  }
  return null;
}
