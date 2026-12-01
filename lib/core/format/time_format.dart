String _two(int n) => n.toString().padLeft(2, '0');

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "01 Dec 16:09"
String formatDateTime(DateTime t) =>
    '${_two(t.day)} ${_months[t.month - 1]} ${_two(t.hour)}:${_two(t.minute)}';

/// "just now", "12 min ago", "3 h ago"; 24 saatten eskiyse tarih
String formatRelative(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'just now'; // telefonun saati biraz gerideyse fark negatif olabilir
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  return formatDateTime(time);
}