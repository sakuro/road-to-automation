# Project

Factorio mod.

# Development

## Git workflow

The default branch is protected: direct pushes and force pushes are rejected, deletion is disallowed. Make changes on a branch and open a pull request; see CONTRIBUTING.md for PR conventions.

## Available tasks

Run `mise tasks ls -l` to list tasks defined in this project. The `-l` (`--local`) flag excludes tasks inherited from mise's global config, which are unrelated to this project.

## Build and Install

- `mise run install` - Install to local Factorio mod directory. Uses `git archive` internally, so only committed files are included; commit changes before running.

## Temporary files

Use the `tmp/` directory for temporary files. Create it if it doesn't exist. It is gitignored.

## Lua source layout

Root-level Lua files are limited to the Factorio stage entry points (`settings.lua`, `data.lua`, `control.lua`, and their `-updates`/`-final-fixes` variants). Put additional Lua code in a subdirectory:

- `prototypes/` - declarative prototype definitions (`data:extend({...})`), used from both the settings stage (setting prototypes) and the data stage (item/recipe/entity/etc. prototypes)
- `lib/` - runtime code: control-stage logic and helpers shared across stages

## Comments

Public functions carry a `---` doc comment: a one-line summary, an optional
rationale paragraph (*why*, not *what*), `---@param` per declared parameter in
declaration order, and `---@return` per returned value. "Public" includes a
`local function` the module exports through its `return` or onto its module
table, documented at its definition. `mise run doc-check` enforces that shape. A
comment explaining a single line stays inside the body. The full convention is
CONTRIBUTING.md "Comment conventions".

## Tests

`spec/` holds busted unit tests; run them with `mise run test`.

Cover pure logic only: code that does not touch the Factorio runtime (`game`, `script`, `rendering`, `defines`, `data`, prototype globals). Keep such logic in `lib/` as functions over plain values so a spec can `require` it directly (e.g. `require("lib.foo")`). Runtime-integrated behavior is out of scope for these tests.

`spec/example_spec.lua`, if present, is a placeholder; replace it with real specs.

`spec/helper.lua` runs once before any spec loads. Put setup there that must precede the first `require` of the code under test (e.g. Factorio global stubs). Keep it idempotent.

## Locale

For a non-English locale, take item, entity, and term names from the game's own locale for that language instead of translating them yourself. They live in `data/<mod>/locale/<lang>/` of the Factorio installation, where `<mod>` is `base`, `core`, or one of the expansion mods (`space-age`, `quality`, `elevated-rails`, `recycler`); look in the one that defines the thing.

## Release

Releases are handled by GitHub Actions workflows. Do not run `mise run release:*` tasks manually.

Changelog is managed by `factorix mod changelog` and follows Factorio's changelog.txt specification.

### What to write in changelog.txt

- Regular releases: limit entries to user-visible changes only.
- Initial release: write "Initial release" only, under the `Features` category.

### Updating the changelog during development

`Version: Unreleased` marks the not-yet-released section. The release workflow renames it to the released version and does not open a new one, so between releases `changelog.txt` starts with the last released version. Add a fresh `Unreleased` section at the top for the first user-visible change of a new cycle; put later entries in that same section.

Do not create a section for the next release version directly; version bumping is handled by the GitHub Actions release workflow.

# Scenario mod

Road to Automation is a tutorial for new players, shipped as a scenario mod. Its design lives in `doc/design.ja.md` (Japanese). Read the sections relevant to a task before starting it.

## Working with the design document

- `決定事項` lists settled decisions. Do not change or work around one without asking.
- Sections marked `（案）` are proposals. Follow them by default; when one turns out not to work, say so and suggest an alternative.
- `未決事項と確認すること` lists open questions. When work answers one, remove it from the list and write the answer into the section it affects, in the same pull request.
- The API facts in the document come from the online reference, not from a running game. Verify one before building on it.
- What to teach is chosen narrowly: only what a player cannot progress without, or loses a lot by not knowing. Do not add teaching content that is not in the document; propose it instead.

## Target

Factorio 2.1, base game only. The official expansions may be active, but the tutorial must play the same with and without them: do not use or mention their prototypes or features. The scenario refuses to run, saying which mods to keep, while any other mod is active.

## Scenario layout

- `scenarios/<name>/control.lua` contains a single `require` of the real code under `lib/`, e.g. `require("__road-to-automation__/lib/first-factory")`. A save keeps its own copy of the scenario's files, so code placed there cannot be fixed by a mod update.
- Code for one scenario only goes in `lib/<name>/`, and its specs in `spec/<name>/`. What both scenarios use goes directly in `lib/`. The entry point stays at `lib/<name>.lua`: saves require it from there.
- `scenarios/<name>/locale/` holds only the scenario's name and description, for the same reason. All other text goes in the mod's `locale/`.
- The mod's own `control.lua` also runs in ordinary freeplay. Keep tutorial logic out of it, or leave the file out.
- Scenarios cannot define prototypes. Custom inputs and the like go in `prototypes/`.
- `scenarios/<name>/blueprint.zip` is the map. It is made by hand in the map editor; do not generate or edit it.

`.gitattributes` excludes every file from the archive unless listed. The scenario files need the lines given in `doc/design.ja.md` ("雛形に加える変更"). After adding a new kind of file, commit, run `mise run build`, and check `unzip -l dist/*.zip`.

## Judging player progress

- Judge by result, not by whether the player used a particular control. A player who reaches the goal another way passes.
- Keep the decision itself (given these counts and statuses, is the goal met?) as a pure function in `lib/`, covered by a spec. Reading the game state is a thin layer around it.
- Poll with `script.on_nth_tick(60, ...)`, never every tick.

## Checking against the real game

- To check an API fact or a snippet, use the `factorio-rcon-eval` skill.
- To run the scenario, commit, run `mise run install`, then `factorix launch -- --load-scenario road-to-automation/first-factory`.
- `--test-scenario road-to-automation/<name>` runs a scenario headless until a script calls `script.finish_test(passed)`, and reports the result as the exit code. Confirm with `--help` that the installed version has it.
- How the map feels to walk, how the interface looks, and whether a beginner understands it need a human. Ask for that check and say exactly what to look at.

## Player-facing text

- Write every string in both `en` and `ja`.
- Use the in-game names of items and technologies, in both languages and in the documents. Science packs are "automation science pack" / 「自動化サイエンスパック」 and so on, not "red science" / 「赤サイエンス」.
- In Japanese, a furnace is 「炉」 and the `production` tab is 「完成品」.
- Insert names with `__ITEM__...__`, `__ENTITY__...__`, and so on, in English too, instead of writing them out. Reword the sentence where the capital or the singular reads badly.
- Names in the goal window have a color, and an icon at the first mention. After changing a text, run `lua tools/locale_markup.lua --write locale/*/road-to-automation.cfg`; the rules are at the top of that file.
- Do not write key names or crafting-tab names literally. Use `__CONTROL__...__` and `[item-group=...]` so they match the player's settings and language.
- Show one goal at a time, with a few words on why it matters. No story.

## Language

Write commits, pull requests, code comments, `README.md`, and this file in English. Write `doc/design.ja.md` in Japanese.

# Document Map

- README.md: Project overview; also published as the mod portal description
- doc/design.ja.md: Design of the tutorial (Japanese): decisions, chapters, map, detection, open questions
- CONTRIBUTING.md: Development setup and pull request guidelines
- .scaffold-sync.json / .scaffold-sync.paths: scaffold-drift sync state and tracked-path list; do not delete (see CONTRIBUTING.md "Scaffold drift")

# External References

- [Factorio API](https://lua-api.factorio.com/latest/)
- [Factorio Wiki](https://wiki.factorio.com/)
- [factorio-data](https://github.com/wube/factorio-data): the base game's data definitions; clone locally if needed
- Game directories (mod dir, user dir, data dir, etc.): `factorix path --json | jq -r .<field>` (e.g. `.mod_dir`)
- Other mods: to investigate a mod's contents, download it with `factorix mod download <mod-name> -d tmp` rather than guessing; if its source is on GitHub or Codeberg, refer to that as well
- Game terminology: use the wording in the locale files under the data directory (`<data_dir>/<base|space-age|...>/locale/<lang>/*.cfg`) so that terms match the game
