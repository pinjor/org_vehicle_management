// Postgres / JSON often encode numerics as strings — never use `as num`.

num? parseNum(dynamic v) {
  if (v == null) return null;
  if (v is num) return v;
  return num.tryParse(v.toString().trim());
}

double? parseCoord(dynamic v) => parseNum(v)?.toDouble();

int? parseInt(dynamic v) => parseNum(v)?.toInt();

int parseIntOr(dynamic v, [int fallback = 0]) => parseInt(v) ?? fallback;
