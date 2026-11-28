import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static String formatRelativeOrFull(DateTime? dateTime) {
    if (dateTime == null) {
      return 'À l\'instant';
    }

    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60) {
      return 'À l\'instant';
    }
    if (diff.inMinutes < 60) {
      return 'Il y a ${diff.inMinutes} min';
    }
    if (diff.inHours < 24) {
      return 'Il y a ${diff.inHours} h';
    }
    if (diff.inDays < 7) {
      return 'Il y a ${diff.inDays} j';
    }

    return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
  }
}