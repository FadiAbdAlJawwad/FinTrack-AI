import '../../domain/time/clock.dart';
import '../../domain/time/local_date.dart';

class SystemClock implements Clock {
  SystemClock([this._now = DateTime.now]);

  // ignore: unused_field
  final DateTime Function() _now;

  @override
  LocalDate localToday() {
    throw UnimplementedError();
  }
}
