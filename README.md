# Flutter PilotKit

Flutter PilotKit is a local automation and diagnostics toolkit for running Flutter apps. It lets AI agents, MCP clients, scripts, and terminal users inspect a live Flutter UI, perform gestures, collect screenshots/logs, trigger hot reload, and investigate rebuild hotspots through Flutter VM Service extensions.

PilotKit is built for debug and profile workflows. In release builds the runtime does not register VM Service extensions.

## What It Gives You

- Inspect visible interactive widgets and the structured Flutter element tree.
- Tap, double tap, long press, drag, swipe, scroll, and enter text.
- Match widgets by `ValueKey<String>`, text, type, tree path, uid, focus, or coordinates.
- Capture Flutter screenshots and in-app logs.
- Collect reproducible debug bundles with logs, screenshots, UI tree, rebuild data, and a Markdown report.
- Drive apps from a CLI, an MCP server, or YAML scripts.
- Track rebuild hotspots when `enableRebuildTracking` is enabled.

## Packages

This repository is a small monorepo:

| Package | Purpose |
| --- | --- |
| `packages/flutter_pilotkit_claw` | Flutter runtime package installed in the target app. It registers `ext.flutter.flutter_pilotkit.*` VM Service extensions. |
| `packages/flutter_pilotkit_mcp` | MCP server that exposes PilotKit tools to AI clients. |
| `packages/flutter_pilotkit_cli` | Node.js CLI, available as `flutter_pilotkit_cli` or `fpk`, for terminal automation and CI/debug scripts. |
| `example` | Demo Flutter app used for manual verification. |

## Architecture

```mermaid
flowchart LR
  A["Flutter app"] --> B["flutter_pilotkit_claw"]
  B --> C["Flutter VM Service extensions"]
  C --> D["flutter_pilotkit_cli"]
  C --> E["flutter_pilotkit_mcp"]
  D --> F["Scripts / terminal / CI"]
  E --> G["AI clients with MCP support"]
```

The runtime package stays inside your app. The CLI and MCP server connect to the app's VM Service URI and call PilotKit's registered extensions.

## Requirements

- Flutter app running in debug or profile mode.
- Dart SDK `>=3.4.0 <4.0.0`.
- Flutter `>=3.16.0` for the runtime package.
- Node.js `>=18` for the CLI.

## Install In A Flutter App

Add the runtime package to your app:

```yaml
dependencies:
  flutter_pilotkit_claw:
    path: ../flutter_pilotkit/packages/flutter_pilotkit_claw
```

For a published package, replace the `path` dependency with your package source.

Then initialize PilotKit before `runApp`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_pilotkit_claw/flutter_pilotkit_claw.dart';

void main() {
  FlutterPilotKitBinding.captureLogs(() {
    FlutterPilotKitBinding.ensureInitialized(
      const FlutterPilotKitConfiguration(
        enableRebuildTracking: true,
        showTapFeedback: true,
      ),
    );

    runApp(const RepaintBoundary(child: MyApp()));
  });
}
```

`captureLogs` mirrors `print` output and uncaught zone errors into PilotKit's log buffer. `RepaintBoundary` helps screenshot capture stay reliable.

## Run The Example

```bash
dart pub get
cd example
flutter run
```

When Flutter prints the VM Service URL, convert it to a WebSocket URI if needed:

```text
http://127.0.0.1:50378/abc=/
ws://127.0.0.1:50378/abc=/ws
```

Some platforms first print a debug connection URL that redirects to the actual VM Service. Open the URL or inspect the redirect to find the final VM Service address.

## CLI Usage

Build the CLI:

```bash
cd packages/flutter_pilotkit_cli
npm install
npm run build
```

Check that a running app is reachable:

```bash
node dist/index.js --uri "ws://127.0.0.1:50378/abc=/ws" doctor
```

Common commands:

```bash
# Inspect the visible UI.
node dist/index.js --uri "$VM_SERVICE_URI" get-interactive-elements
node dist/index.js --uri "$VM_SERVICE_URI" get-element-tree

# Tap by ValueKey, text, or coordinates.
node dist/index.js --uri "$VM_SERVICE_URI" tap --key open_forms
node dist/index.js --uri "$VM_SERVICE_URI" tap --text Submit
node dist/index.js --uri "$VM_SERVICE_URI" tap --x 120 --y 240

# Enter text and assert UI state.
node dist/index.js --uri "$VM_SERVICE_URI" enter-text --key name_input --input "Ada"
node dist/index.js --uri "$VM_SERVICE_URI" assert-element --text "Value: Ada"

# Capture logs and screenshots.
node dist/index.js --uri "$VM_SERVICE_URI" get-logs --limit 80
node dist/index.js --uri "$VM_SERVICE_URI" take-screenshots -o /tmp/pilotkit.png --numbered

# Trigger hot reload.
node dist/index.js --uri "$VM_SERVICE_URI" hot-reload
```

You can also persist the URI:

```bash
node dist/index.js connect --uri "$VM_SERVICE_URI"
node dist/index.js doctor
```

## Debug Session Bundles

For bug investigation, use the bundled collector:

```bash
node dist/index.js --uri "$VM_SERVICE_URI" debug-session start -o /tmp/pilotkit_case --note "before repro"

# Reproduce the issue in the app.

node dist/index.js --uri "$VM_SERVICE_URI" debug-session collect \
  -o /tmp/pilotkit_case \
  --label "checkout button does not respond"
```

The output directory contains:

- `bug_report.md`
- `logs.json`
- `interactive_elements.json`
- `element_tree.json`
- `rebuild_snapshot.json`
- screenshot PNG files
- `manifest.json`

Sensitive tokens in common headers and URL fields are redacted before writing reports to disk.

## MCP Usage

Run the MCP server:

```bash
cd packages/flutter_pilotkit_mcp
dart run bin/flutter_pilotkit_mcp.dart
```

For clients that support command-based MCP servers, configure a server similar to:

```json
{
  "mcpServers": {
    "flutter-pilotkit": {
      "command": "dart",
      "args": [
        "run",
        "bin/flutter_pilotkit_mcp.dart"
      ],
      "cwd": "packages/flutter_pilotkit_mcp"
    }
  }
}
```

After the MCP server starts, call its `connect` tool with your VM Service WebSocket URI, then use tools such as `get_element_tree`, `tap`, `enter_text`, `take_screenshots`, and `get_logs`.

## YAML Scripts

The CLI can run simple YAML automation scripts:

```yaml
steps:
  - tap:
      key: open_forms
  - enterText:
      key: name_input
      input: Ada
  - tap:
      key: submit_form
  - assertElement:
      text: "Value: Ada"
```

Run it with:

```bash
node dist/index.js --uri "$VM_SERVICE_URI" run ./pilotkit.yaml
```

## Matching Strategy

Prefer stable matchers in this order:

1. `ValueKey<String>` with `--key`.
2. `uid` or `path` from `get-element-tree` for a specific runtime node.
3. Visible `--text` when text is stable.
4. `--type` for broad inspection.
5. Coordinates only for fallback device-style interactions.

## Development

Install dependencies:

```bash
dart pub get
cd packages/flutter_pilotkit_cli && npm install
```

Run checks:

```bash
dart run tool/version.dart
cd packages/flutter_pilotkit_mcp && dart analyze --fatal-infos lib bin
cd packages/flutter_pilotkit_mcp && dart test
cd packages/flutter_pilotkit_claw && flutter analyze --fatal-infos lib
cd packages/flutter_pilotkit_claw && flutter test
cd packages/flutter_pilotkit_cli && npm run typecheck && npm test
```

The GitHub Actions workflow in `.github/workflows/ci.yaml` runs the same core checks.

## Repository Hygiene

Generated directories such as `.dart_tool`, `build`, `dist`, `node_modules`, and local VM Service files are ignored. Build the CLI before publishing the npm package.

## Security Notes

PilotKit is intended for local development and testing. It exposes powerful app inspection and interaction controls over the Flutter VM Service. Do not expose a debug/profile VM Service port to untrusted networks.

## Contributing

Issues and pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before proposing larger changes.

## License

Flutter PilotKit is licensed under the [Apache License 2.0](LICENSE).
