# flutter_pilotkit_cli

Node.js CLI for Flutter PilotKit.

The CLI connects to a running Flutter app through the Flutter VM Service and calls PilotKit extensions registered by `flutter_pilotkit_claw`.

## Install Locally

```bash
npm install
npm run build
```

## Usage

```bash
node dist/index.js --uri "ws://127.0.0.1:50378/abc=/ws" doctor
```

You can also persist the URI:

```bash
node dist/index.js connect --uri "ws://127.0.0.1:50378/abc=/ws"
node dist/index.js doctor
```

## Common Commands

```bash
node dist/index.js get-interactive-elements
node dist/index.js get-element-tree
node dist/index.js tap --key open_forms
node dist/index.js enter-text --key name_input --input Ada
node dist/index.js assert-element --text "Value: Ada"
node dist/index.js get-logs --limit 80
node dist/index.js take-screenshots -o /tmp/pilotkit.png --numbered
node dist/index.js debug-session collect -o /tmp/pilotkit_case --label "bug repro"
```

Run `node dist/index.js --help` for the full command list.

See the repository README for Flutter integration and MCP usage.
