final _bdMobile = RegExp(r'^\+8801[3-9]\d{8}$');

String? normalizeBdPhone(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  if (digits.startsWith('880')) digits = digits.substring(3);
  if (digits.startsWith('0')) digits = digits.substring(1);
  if (digits.length != 10 || !digits.startsWith('1')) return null;
  final e164 = '+880$digits';
  return _bdMobile.hasMatch(e164) ? e164 : null;
}

bool isValidBdPhone(String input) => normalizeBdPhone(input) != null;

String formatBdPhone(String e164) {
  final n = e164.replaceAll(RegExp(r'\D'), '');
  if (!n.startsWith('880') || n.length < 13) return e164;
  final local = n.substring(3);
  return '+880 ${local.substring(0, 4)} ${local.substring(4)}';
}

String maskBdPhoneInput(String value) {
  var digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('880')) digits = digits.substring(3);
  if (digits.startsWith('0')) digits = digits.substring(1);
  if (digits.length > 10) digits = digits.substring(0, 10);
  return digits;
}
