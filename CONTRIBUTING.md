# Contributing

Thanks for helping improve Flutter PilotKit.

## Development Setup

```bash
dart pub get
cd packages/flutter_pilotkit_cli && npm install
```

## Checks

Run the relevant checks before opening a pull request:

```bash
dart run tool/version.dart
cd packages/flutter_pilotkit_mcp && dart analyze --fatal-infos lib bin
cd packages/flutter_pilotkit_mcp && dart test
cd packages/flutter_pilotkit_claw && flutter analyze --fatal-infos lib
cd packages/flutter_pilotkit_claw && flutter test
cd packages/flutter_pilotkit_cli && npm run typecheck && npm test
```

## Pull Request Guidelines

- Keep changes focused and small enough to review.
- Add or update tests for behavior changes.
- Update `README.md` and package READMEs when user-facing commands or APIs change.
- Avoid committing generated folders such as `.dart_tool`, `build`, `dist`, and `node_modules`.
- Prefer stable widget targeting examples based on `ValueKey<String>`.

## Architecture Guidelines

- Define protocol names before adding new runtime, MCP, or CLI features.
- Keep the Flutter runtime package lightweight and debug/profile oriented.
- Keep CLI and MCP behavior aligned so both clients expose the same core capabilities.
- Avoid app-specific assumptions in the core runtime.

## Reporting Bugs

When possible, include:

- Flutter version and target platform.
- VM Service URI shape, with secrets removed.
- PilotKit package versions.
- CLI or MCP command used.
- A `debug-session collect` bundle, with sensitive data reviewed before sharing.
