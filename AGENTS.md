# AGENTS.md

## Repository Shape

This workspace contains a rewritten Flutter PilotKit implementation with the same public package and executable names as the original project:

- `packages/flutter_pilotkit_claw`: in-app Flutter runtime that registers `ext.flutter.flutter_pilotkit.*` VM service extensions.
- `packages/flutter_pilotkit_mcp`: Dart MCP server that bridges AI clients to a running Flutter app.
- `packages/flutter_pilotkit_cli`: TypeScript CLI that drives the same runtime without MCP.
- `example`: demo app used for manual verification.
- `tool`: release/version utilities.

## Useful Commands

Use the Flutter SDK available on this machine:

- `dart pub get`
- `flutter pub get`
- `dart run tool/version.dart`
- `cd packages/flutter_pilotkit_mcp && dart analyze --fatal-infos lib bin`
- `cd packages/flutter_pilotkit_claw && flutter analyze --fatal-infos lib`
- `cd packages/flutter_pilotkit_claw && flutter test`
- `cd packages/flutter_pilotkit_mcp && dart test`
- `cd packages/flutter_pilotkit_cli && npm test`

## Architecture Notes

The runtime is intentionally split by responsibility:

- `core`: binding composition root and configuration.
- `protocol`: stable wire names and response helpers.
- `tree`: element tree collection and public node shape.
- `matching`: widget matchers and element lookup.
- `input`: gestures, text entry, scrolling.
- `diagnostics`: logs, screenshots, rebuild statistics.
- `navigation`: Navigator control.
- `ui`: optional tap feedback overlay.

Add new features by defining the protocol name first, then implementing runtime service, MCP connector method, MCP tool, and CLI command.
