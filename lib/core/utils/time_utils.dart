import 'package:timeago/timeago.dart' as timeago;

String formatRelative(DateTime date) {
  return timeago.format(date, allowFromNow: true);
}

String formatChatTime(DateTime date) {
  final now = DateTime.now();
  final local = date.toLocal();
  if (now.difference(local).inDays == 0) {
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
  return '${local.day}/${local.month}/${local.year}';
}
