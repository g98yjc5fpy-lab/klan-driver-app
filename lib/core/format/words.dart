String prettyWords(String? raw, {String fallback = ''}) {
  if (raw == null || raw.trim().isEmpty) return fallback;
  final text = raw.replaceAll('_', ' ').trim();
  return text[0].toUpperCase() + text.substring(1);
}
