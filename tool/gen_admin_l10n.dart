// Makes the Dart code for the texts of the dashboard:
//   dart run tool/gen_admin_l10n.dart
//
// The dashboard has its own language files, so the phone app does not carry
// them. `flutter gen-l10n` reads only one l10n.yaml per project (the one of
// the phone app), so this runs it in a temporary project and copies the
// result back.
import 'dart:io';

Future<void> main() async {
  const String home = 'lib/features/admin/l10n';
  final Directory temp = Directory.systemTemp.createTempSync('admin_l10n');
  try {
    File('${temp.path}/pubspec.yaml').writeAsStringSync(
      'name: admin_l10n\nenvironment:\n  sdk: ^3.14.0\n'
      'flutter:\n  generate: true\n',
    );
    File('${temp.path}/l10n.yaml').writeAsStringSync(
      'arb-dir: arb\ntemplate-arb-file: admin_en.arb\noutput-dir: generated\n'
      'output-localization-file: admin_localizations.dart\n'
      'output-class: AdminLocalizations\nnullable-getter: false\n'
      'required-resource-attributes: false\n',
    );
    _copy('$home/arb', '${temp.path}/arb');
    final ProcessResult result = await Process.run(
      'flutter',
      <String>['gen-l10n'],
      workingDirectory: temp.path,
      runInShell: true,
    );
    if (result.exitCode != 0) {
      stderr.writeln('${result.stdout}\n${result.stderr}');
      exitCode = 1;
      return;
    }
    _copy('${temp.path}/generated', '$home/generated');
    stdout.writeln('Made $home/generated');
  } finally {
    temp.deleteSync(recursive: true);
  }
}

void _copy(String from, String to) {
  Directory(to).createSync(recursive: true);
  for (final File f in Directory(from).listSync().whereType<File>()) {
    f.copySync('$to/${f.uri.pathSegments.last}');
  }
}
