String _two(int value) => value.toString().padLeft(2, '0');

/// Hora local `HH:mm`.
String timeLabel(DateTime value) {
  final local = value.toLocal();
  return '${_two(local.hour)}:${_two(local.minute)}';
}

bool isSameDay(DateTime a, DateTime b) {
  final first = a.toLocal();
  final second = b.toLocal();
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

/// `Hoy`, `Ayer` o `dd/mm/aaaa` respecto de [now].
String dayLabel(DateTime value, DateTime now) {
  final local = value.toLocal();
  final today = now.toLocal();
  if (isSameDay(local, today)) {
    return 'Hoy';
  }
  if (isSameDay(local, DateTime(today.year, today.month, today.day - 1))) {
    return 'Ayer';
  }
  return '${_two(local.day)}/${_two(local.month)}/${local.year}';
}

/// Texto relativo de la última actividad, por ejemplo `hace 5 min`.
String lastActivityLabel(DateTime value, DateTime now) {
  final elapsed = now.difference(value);
  if (elapsed.inMinutes < 1) {
    return 'hace un momento';
  }
  if (elapsed.inMinutes < 60) {
    return 'hace ${elapsed.inMinutes} min';
  }
  return '${dayLabel(value, now).toLowerCase()} a las ${timeLabel(value)}';
}
