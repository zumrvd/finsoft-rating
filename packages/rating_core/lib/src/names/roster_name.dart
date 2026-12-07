import 'name_normalizer.dart';

final RegExp _rosterNamePattern = RegExp(r'^[a-z]+\. [a-z]+$');

/// Whether [name] is a valid roster name (A-020): lower-case English letters
/// written as `ad. soyad`, for example `orkhan. hasanov`.
///
/// Exactly one first name, a dot, one space and one surname; no other
/// characters, no outer or double spaces, and at most
/// [maxEmployeeNameLength] characters. The check is exact: callers must not
/// rely on it to clean a name.
bool isValidRosterName(String name) =>
    name.length <= maxEmployeeNameLength && _rosterNamePattern.hasMatch(name);
