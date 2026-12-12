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

/// "21:32" (liste satırının sağındaki saat; gün zaten grup başlığında yazıyor)
String formatTime(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

/// Listede gün başlığı: "Today", "Yesterday", "01 Dec"; başka yılsa "01 Dec 2025".
/// [now] testlerde sabit bir "şimdi" vermek için (varsayılan: gerçek saat).
String formatDayHeader(DateTime t, {DateTime? now}) {
  final today = _dateOnly(now ?? DateTime.now());
  final day = _dateOnly(t);
  // Saat farkını 24'e bölüp yuvarla: yaz saati geçişinde bir gün 23/25 saat olabilir
  final daysAgo = (today.difference(day).inHours / 24).round();
  if (daysAgo == 0) return 'Today';
  if (daysAgo == 1) return 'Yesterday';
  final base = '${_two(t.day)} ${_months[t.month - 1]}';
  return t.year == today.year ? base : '$base ${t.year}';
}

/// İki zaman aynı takvim gününde mi (gruplama için)
bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Özet kutusu için kısa süre: "just now", "5m ago", "3h ago", "11d ago"
String formatAgoShort(DateTime t, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(t);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

DateTime _dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);
