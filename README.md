# Canvas

Canvas is a Flutter app that holds many small apps. You describe a mini app in a chat. An AI agent builds it inside Canvas. Each mini app is Stac JSON (generative UI) on top of one shared local data store.

The agent also works as your assistant. It can read and change the data of all mini apps when you ask.

Canvas uses the `flutter-starter-app` template: Clean Architecture, BLoC, GetIt, go_router, Drift, and an atomic design system.

---

## What it does

1. You type a request, for example "Build an expense tracker with categories".
2. The agent (Claude, OpenAI or Gemini) plans the collections and the screen.
3. The agent calls the `create_app` tool. Canvas checks the input and saves it.
4. The new mini app shows on the canvas (home screen). You open it and use it offline.
5. Later you ask "What did I spend on food this week?". The agent reads the shared store and answers.

On the first launch, Canvas adds a sample To-Do mini app. The runtime works before you add an API key.

---

## Architecture

```
            ┌──────────────── Canvas (Flutter host) ────────────────┐
 Chat ───▶  │ AgentRunner ─▶ LlmClient (Claude / OpenAI / Gemini)   │
            │      │                                                │
            │      ▼ tool calls                                     │
            │ AgentToolbox ─▶ MiniAppBuilder ─▶ SpecValidator        │
            │      │               │                                │
            │      ▼               ▼                                │
            │ DataStoreRepository  MiniAppRepository   (Drift/SQLite)│
            │      ▲                                                │
            │      │ watch / write                                  │
 Mini app ─▶│ MiniAppStateBinder ─▶ Stac state ─▶ Stac widgets       │
            │ canvas* actions ───────────────────▲                  │
            └───────────────────────────────────────────────────────┘
```

### Main parts

| Part | Folder | Job |
|---|---|---|
| Shared data store | `lib/features/data_store/` | Collections with schemas, and records as JSON in SQLite. Checks and converts values. |
| Mini apps | `lib/features/mini_apps/` | The mini app spec, the builder that checks and saves it, and the runtime that renders it. |
| Agent | `lib/features/agent/` | Model clients, the tool loop, the tools, the chat screen and the AI settings. |

### The mini app spec

A mini app is one JSON document:

```json
{
  "collections": ["tasks"],
  "derived": {"openCount": "length(filter(tasks, item.done != true))"},
  "initialState": {"view": "all"},
  "screen": {"type": "scaffold", "body": {"...": "Stac JSON"}}
}
```

- `collections`: the runtime copies the records of each collection into the Stac state key with the same name. `{{tasks}}` is then a list of records. The list updates after each change.
- `derived`: Stac state keys that Stac computes from expressions.
- `initialState`: Stac state values that the runtime sets when the app opens.
- `screen`: the Stac root. It is a `scaffold` without an `appBar`. The host page shows the title bar.

See `lib/features/mini_apps/data/samples/sample_apps.dart` for a complete example.

### Canvas actions

Stac does not know the shared store. Canvas adds these Stac actions:

| Action | Job |
|---|---|
| `canvasInsert` | Adds a record. `values` can read form fields, for example `{{form.title}}`. |
| `canvasUpdate` | Changes the record with `id`, or the records that match `where`. |
| `canvasToggle` | Flips a boolean field of one record. |
| `canvasDelete` | Deletes the record with `id`, or the records that match `where`. |
| `canvasAskAgent` | Opens the agent chat with a prompt. |

The data actions also accept `confirm`, `resetForm`, `onSuccess` and `onError`.

Canvas also adds one widget. `canvasSheet` is the root of a bottom sheet with a form. It keeps the form above the keyboard.

### Agent tools

| Tool | Approval |
|---|---|
| `list_apps`, `get_app`, `open_app` | No |
| `create_app`, `update_app` | No |
| `delete_app` | Yes |
| `list_collections`, `save_collection` | No |
| `query_records`, `insert_records` | No |
| `update_records` | Yes, if the change has no `id` |
| `delete_records` | Yes |

If a tool input is wrong, the tool returns an error result. The model reads the error and corrects its next call.

### Safety rules

- `SpecValidator` allows only known Stac widgets and actions.
- Mini apps cannot use the network. The validator blocks `networkRequest`, `networkWidget`, `dynamicView` and `image`.
- The app keeps API keys in secure storage (Keychain or Keystore).
- The model HTTP client has no logging interceptor, so keys do not go into logs.

---

## Getting started

### Prerequisites

- Flutter 3.44 or later, Dart 3.12 or later
- An API key for Claude, OpenAI or Gemini

### First-time setup

```bash
# 1. Install the packages.
flutter pub get

# 2. Generate the Drift database code (app_database.g.dart).
dart run build_runner build --delete-conflicting-outputs

# 3. Generate the localizations.
flutter gen-l10n

# 4. Format the code. CI checks the format.
dart format lib test

# 5. Copy the environment file.
cp .env.dev.example .env.dev
```

### Run

```bash
flutter run --flavor dev --dart-define-from-file=.env.dev
```

### Connect a model

1. Open Settings > AI model.
2. Select Claude, OpenAI or Gemini.
3. Enter the API key. Change the model if you want.
4. Tap Save.

| Provider | Default model | Endpoint |
|---|---|---|
| Claude | `claude-sonnet-5-5` | Messages API, `anthropic-version: 2026-10-21` |
| OpenAI | `gpt-6.2-astra` | Chat Completions API |
| Gemini | `gemini-3.8-flash` | Gemini API `generateContent` (`v1beta`) |

For OpenAI, you can set a different base URL. Any endpoint that is compatible with Chat Completions works.

Get a Gemini key in Google AI Studio. Gemini 3 and later models return a thought signature with each tool call. The Gemini client keeps the original model parts and sends them back unchanged, because the API rejects a tool loop without them.

---

## Testing

```bash
flutter test
```

The data store, builder and agent tests use an in-memory SQLite database. macOS has SQLite. On Linux, install `libsqlite3-dev`.

| Test | What it checks |
|---|---|
| `test/features/data_store/` | Value conversion, schema rules, queries, the Drift repository |
| `test/features/mini_apps/` | The spec validator and the builder |
| `test/features/agent/` | Message conversion for all three providers, the tools, the agent loop |

---

## Notes

- Stac is pinned to `2.0.0-dev.1`. This version adds state, list templates, `updateList` and expressions. Check the Stac changelog before you upgrade.
- The Stac state registry is global. The runtime counts the users of each key. It removes a key when the last mini app that uses it closes.
- Mini apps are local to the device. There is no sync yet.
