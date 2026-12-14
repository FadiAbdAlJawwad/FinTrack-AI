enum NoteError { tooLong }

sealed class NoteResult {
  const NoteResult();
}

final class ValidNote extends NoteResult {
  const ValidNote(this.value);

  final Note value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValidNote &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class NoNote extends NoteResult {
  const NoNote();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoNote && runtimeType == other.runtimeType;

  @override
  int get hashCode => 0;
}

final class InvalidNote extends NoteResult {
  const InvalidNote(this.error);

  final NoteError error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvalidNote &&
          runtimeType == other.runtimeType &&
          error == other.error;

  @override
  int get hashCode => error.hashCode;
}

final class Note {
  const Note._(this.value);

  final String value;
  static const maxCodePoints = 500;

  /// Trims, then: empty → NoNote (saved as no note); 1..500 Unicode code points → ValidNote; more → InvalidNote(tooLong) (AC-05.11, P-5).
  static NoteResult parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const NoNote();
    }
    if (trimmed.runes.length > maxCodePoints) {
      return const InvalidNote(NoteError.tooLong);
    }
    return ValidNote(Note._(trimmed));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Note && runtimeType == other.runtimeType && value == other.value;

  @override
  int get hashCode => value.hashCode;
}
