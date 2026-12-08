import 'json_num.dart';

String? routeLine(List<Map<String, dynamic>>? points) {
  if (points == null || points.isEmpty) return null;
  final sorted = [...points]..sort((a, b) {
      final as = parseIntOr(a['sequence']);
      final bs = parseIntOr(b['sequence']);
      return as.compareTo(bs);
    });
  final names = sorted
      .map((p) => (p['name'] as String?)?.trim() ?? '')
      .where((n) => n.isNotEmpty)
      .toList();
  if (names.isEmpty) return null;
  return names.join(' → ');
}

String? routeLineCompact(List<Map<String, dynamic>>? points) {
  final full = routeLine(points);
  if (full == null) return null;
  final parts = full.split(' → ');
  if (parts.length <= 4) return full;
  final mid = parts.length - 2;
  return '${parts.first} → $mid stops → ${parts.last}';
}
