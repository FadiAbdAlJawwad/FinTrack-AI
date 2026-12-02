import '../../domain/time/clock.dart';
import '../../domain/time/local_date.dart';

class SystemClock implements Clock {
  SystemClock([this._now = DateTime.now]);

  final DateTime Function() _now;

  @override
  LocalDate localToday() {
    final now = _now().toLocal();
    return LocalDate(now.year, now.month, now.day);
  }
}
