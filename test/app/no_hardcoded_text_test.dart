import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Files whose Azerbaijani literals are data, not interface text: matching
/// tokens of the parser profile and the fictional debug roster.
const _dataFiles = {
  'lib/application/ports/parser_profile.dart',
  'lib/data/seed/mock_roster_seed.dart',
};

final _azLetters = RegExp('[ƏəĞğİıÖöÜüŞşÇç]');
final _stringLiteral = RegExp(
  r"'([^'\\]|\\.)*'"
  '|'
  r'"([^"\\]|\\.)*"',
);

/// Widget arguments that are always shown to the user.
final _uiLiteral = RegExp(
  r"""(Text|Tooltip|SelectableText)\(\s*['"]|"""
  r"""\b(tooltip|label|labelText|hintText|title|message|semanticLabel)"""
  r"""\s*:\s*['"]""",
);

Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .where((f) => !p.split(f.path).contains('l10n'));

String _code(String line) {
  final t = line.trimLeft();
  return t.startsWith('//') ? '' : line;
}

void main() {
  test('no Azerbaijani text is hardcoded in lib/ outside the ARB file', () {
    final offenders = <String>[];
    for (final file in _dartFiles('lib')) {
      final rel = p.posix.joinAll(p.split(p.relative(file.path)));
      if (_dataFiles.contains(rel)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        for (final m in _stringLiteral.allMatches(_code(lines[i]))) {
          if (_azLetters.hasMatch(m.group(0)!)) offenders.add('$rel:${i + 1}');
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('widgets in lib/app, lib/features, lib/widgets and lib/theme take '
      'no string literals as user-facing text', () {
    final offenders = <String>[];
    for (final dir in ['lib/app', 'lib/features', 'lib/widgets', 'lib/theme']) {
      for (final file in _dartFiles(dir)) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (_uiLiteral.hasMatch(_code(lines[i]))) {
            offenders.add('${file.path}:${i + 1}');
          }
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('colours, font sizes and font weights other than normal and bold '
      'live only in lib/theme (DESIGN.md rule 7)', () {
    final literal = RegExp(
      r'\bColor\(|\bColors\.(?!transparent\b)|Color\.from|fontSize\s*:\s*\d|'
      r'FontWeight\.w[1-9]00',
    );
    final offenders = <String>[];
    for (final file in _dartFiles('lib')) {
      final rel = p.posix.joinAll(p.split(p.relative(file.path)));
      if (rel.startsWith('lib/theme/') || rel.endsWith('.g.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (literal.hasMatch(_code(lines[i]))) offenders.add('$rel:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });
}
