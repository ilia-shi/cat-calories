# Agent guide — Cat Calories

Instructions for AI coding agents working in this repo. Tool-agnostic; any assistant
that reads repo instruction files can use this. (Claude Code reads it via `CLAUDE.md`,
which imports this file.)

## What this is

A calorie-tracking app: a Flutter mobile app (`lib/`) backed by a standalone Dart sync
server (`packages/server`), sharing a pure-Dart domain (`packages/core`), plus a
React/Vite web client (`web/`). The API contract in `api/openapi.yaml` is the single
source of truth — web TypeScript types are generated from it.

See `README.md` for the full feature list and project layout.

## Agent skills

Skills live in `skills/<name>/SKILL.md` — this is the single source of truth. The
tool-specific dirs are symlinks to it, so both assistants share one copy:
`.claude/skills` → `../skills` and `.opencode/skill` → `../skills`. Edit files under
`skills/` directly; never edit through the symlinks or copy them, or the two tools
will drift.

## OpenSpec

Spec-driven changes use [OpenSpec](https://github.com/Fission-AI/OpenSpec): specs in
`openspec/specs/`, in-flight changes in `openspec/changes/`, project context and
artifact rules in `openspec/config.yaml`. Workflow: `/opsx:propose` → `/opsx:apply` →
`/opsx:archive` (OpenCode: `/opsx-propose` etc.). `openspec init`/`openspec update`
also writes a copy of its skills to `.opencode/skills/` — delete that dir afterwards;
OpenCode already gets them from `skills/` through the `.opencode/skill` symlink.

## Key references

- **Architecture & adding a feature** → [docs/architecture.md](docs/architecture.md).
  Read this before adding a feature, model, repository, migration, or any import that
  crosses features/layers. It documents the `import_lint` boundaries.
- **UI conventions** → [docs/ui-conventions.md](docs/ui-conventions.md). Read before
  building or editing any widget: reuse shared components, use squircles (not rounded
  rectangles) on rectangular shapes, check spacing/curvature symmetry, keep widgets
  small (~200-line cap, split into sub-widget classes), and never draw under the status
  bar: open every bottom sheet with `AppBottomSheet.show`, not `showModalBottomSheet`.
- **Testing & verification** → [docs/testing.md](docs/testing.md). What to run for a
  given change; note that `make test` does not run package-level unit tests.
- **Server specifics** → [packages/server/CLAUDE.md](packages/server/CLAUDE.md)
  (routes, env vars, build/run).

## Rules of thumb

- **Respect the layering.** `packages/core` never imports Flutter or the app. Features
  under `lib/features/<f>` never import sibling features — go through `core`, `common`,
  or `app`. `data/` never imports `ui/`. Details in
  [docs/architecture.md](docs/architecture.md).
- **Keep the API contract in lock-step.** After changing `api/openapi.yaml` or any
  server JSON shape, run `make test-dart` and `make test-web` (the latter regenerates
  `web/src/generated-api.d.ts`).
- **Always brace flow control.** Never write a brace-less `if`/`else`/`for`/`while`
  body, not even one-liners like `if (x) return;`. Use `if (x) { return; }` on
  separate lines. The analyzer enforces this (`curly_braces_in_flow_control_structures`
  + `always_put_control_body_on_new_line` in `analysis_options.yaml`).
- **Verify before claiming done.** `flutter analyze` + `make arch` for app/architecture
  changes; `dart test` in the touched package for logic changes. See
  [docs/testing.md](docs/testing.md).

## Common commands

```bash
flutter run            # run the mobile app
make server            # server + web via docker-compose
make dev               # full stack incl. Casdoor OAuth + Traefik
make test              # Dart schema test + web type-check + server analyze
make arch              # import_lint architecture boundary check
```
