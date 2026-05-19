import 'dart:io';

Future<void> main() async {
  final claw = _versionOf(File('packages/flutter_pilotkit_claw/pubspec.yaml'));
  final mcp = _versionOf(File('packages/flutter_pilotkit_mcp/pubspec.yaml'));
  if (claw != mcp) {
    stderr.writeln('Version mismatch: claw=$claw mcp=$mcp');
    exitCode = 1;
    return;
  }
  await File('packages/flutter_pilotkit_mcp/lib/src/version.g.dart')
      .writeAsString("const String version = '$mcp';\n");
  await File('packages/flutter_pilotkit_cli/src/protocol.ts').writeAsString(
    (await File('packages/flutter_pilotkit_cli/src/protocol.ts').readAsString())
        .replaceFirst(RegExp(r"export const VERSION = '[^']+';"),
            "export const VERSION = '$mcp';"),
  );
}

String _versionOf(File file) {
  final match = RegExp(r'^version:\s*(.+)$', multiLine: true)
      .firstMatch(file.readAsStringSync());
  if (match == null) throw StateError('No version in ${file.path}');
  return match.group(1)!.trim();
}
