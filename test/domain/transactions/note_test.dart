import 'package:fin_track_ai/domain/transactions/note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Note.parse', () {
    test('AC-05.11 #1: 500 code points are valid, including 500 emoji (1000 UTF-16 units)', () {
      final ascii500 = 'a' * 500;
      final asciiResult = Note.parse(ascii500);
      expect(
        asciiResult,
        isA<ValidNote>().having((v) => v.value.value, 'value', ascii500),
      );

      final emoji500 = '😀' * 500;
      final emojiResult = Note.parse(emoji500);
      expect(
        emojiResult,
        isA<ValidNote>().having((v) => v.value.value, 'value', emoji500),
      );
    });

    test('AC-05.11 #2: 501 code points are tooLong', () {
      final ascii501 = 'a' * 501;
      final asciiResult = Note.parse(ascii501);
      expect(
        asciiResult,
        isA<InvalidNote>().having((v) => v.error, 'error', NoteError.tooLong),
      );

      final emoji501 = '😀' * 501;
      final emojiResult = Note.parse(emoji501);
      expect(
        emojiResult,
        isA<InvalidNote>().having((v) => v.error, 'error', NoteError.tooLong),
      );
    });

    test('AC-05.11 #3: empty or whitespace-only notes are no note', () {
      expect(Note.parse(''), isA<NoNote>());
      expect(Note.parse('   '), isA<NoNote>());
    });

    test('AC-05.11 #4: the value is trimmed and the length is counted after trimming', () {
      final trimmedResult = Note.parse('  hi  ');
      expect(
        trimmedResult,
        isA<ValidNote>().having((v) => v.value.value, 'value', 'hi'),
      );

      final padded500Result = Note.parse(' ${'a' * 500} ');
      expect(
        padded500Result,
        isA<ValidNote>().having((v) => v.value.value, 'value', 'a' * 500),
      );
    });
  });
}
