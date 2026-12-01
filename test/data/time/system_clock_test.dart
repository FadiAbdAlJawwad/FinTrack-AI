import 'package:fin_track_ai/data/time/system_clock.dart';
import 'package:fin_track_ai/domain/time/local_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('P-19 04 §4 local 23:30 on 2026-11-30 gives LocalDate 2026-11-30', () {
    expect(
      SystemClock(() => DateTime(2026, 11, 30, 23, 30)).localToday(),
      equals(LocalDate(2026, 11, 30)),
    );
  });
}
