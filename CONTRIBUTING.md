# Contributing

Great that you want to make Mochi Squad better.

## Before you start

For larger changes, please open an issue first so we can agree on the direction. Small fixes are welcome directly as a pull request.

## Developing

```bash
swift build          # build the Mac app
./tools/test.sh      # all four test suites (below)
./install.sh         # install to ~/Applications
```

For the Mac app you need macOS 14 and the Xcode command line tools with Swift 6 or newer. For the iPhone app (in `Mobile/`) you need Xcode with an iOS Simulator; how to build it, also for your own iPhone, is in the README under "Build the iPhone app".

### Tests

`./tools/test.sh` runs four suites; `./tools/test.sh mac python` runs only the ones you name.

| Suite | Command it runs | Needs |
|---|---|---|
| `mac` | `swift test` | command line tools |
| `python` | `python3 -m unittest discover -s Tests/python` | command line tools |
| `link` | `cd Packages/MochiLink && swift test` | command line tools |
| `iphone` | `xcodebuild test -project Mobile/MochiPhone.xcodeproj -scheme MochiPhone` on an iPhone simulator | Xcode |

Without Xcode the iPhone suite is skipped with a warning, and the script says so at the end; with `MOCHI_REQUIRE_ALL=1` a skipped suite fails the run. `MOCHI_SIMULATOR` picks the simulator by name or id. Simulator builds need no Apple team.

`main` is the source of truth, and releases are made from it. CI (`.github/workflows/ci.yml`) runs on every push to `main`, `iphone-app` and `media-in-chat` (branches that may stay for longer work) and on every pull request. Both jobs run on macOS 26 with the newest Xcode of the runner: one builds the Mac app and runs `mac`, `python` and `link`; the other runs the `iphone` UI tests on an iOS Simulator and fails if they cannot run.

## Guidelines

- **Small and readable.** A clear function beats a clever one. Comments explain the why.
- **Security first.** An agent's rights are made in `scripts/launcher.py` (rules and sandbox), `Sessions/AgentSession.swift` (session folder, outbox) and `Sessions/SessionManager.swift` (tools, limits). Changes there need tests and a look at [SECURITY.md](SECURITY.md).
- **No new dependencies** without discussion. The Python helpers use only the standard library (Python 3.9). The one exception is the optional WhatsApp link, which needs Node.js and one pinned library; `scripts/whatsapp/package-lock.json` pins its whole tree and is installed with `npm ci`, so regenerate it (`npm install --package-lock-only`) whenever you update Baileys.
- **Language.** Code, comments, commit messages and docs are in English. Every text the user sees exists in English and German and sits at the call site: `t("English", "Deutsch")` in Swift, `common.t(...)` in Python. Texts that agents read (briefings, receipts, tool answers) are English only; agents answer in the language they are addressed in.
- **Interface.** Colours and shapes come from `Sources/MochiSquad/UI/Theme.swift`.
- **Tests.** New logic gets tests; `./tools/test.sh` must be green, with all four suites.

## Sign your work

We ask for no copyright assignment and no contributor license agreement. You keep the copyright of what you contribute, and it comes in under the Apache License 2.0 like the rest of the project.

Add a `Signed-off-by` line to every commit (`git commit -s`). With it you confirm the [Developer Certificate of Origin](https://developercertificate.org) (DCO): that you wrote the change or may contribute it under this license. The line carries the name and e-mail of the commit's author; a GitHub noreply address is fine.

The rule applies to everyone, maintainers included, from the commit that introduced it on. A few later commits on the branch `iphone-app` went in without the line; the published history is left as it is, and every new commit carries it.

## The license stays

Mochi Squad stays under Apache-2.0, free for everyone, at work and in companies too. There will be no switch to a license that charges for work or forbids it.

## Layout

| Path | Content |
|---|---|
| `Sources/MochiSquad/Core` | Data model, storage, language |
| `Sources/MochiSquad/Sessions` | Sessions, collaboration, routines, tool server, messengers |
| `Sources/MochiSquad/UI` | Interface |
| `scripts/` | Python helpers that are copied into the app; `scripts/whatsapp/` is the Node helper for WhatsApp |
| `Packages/MochiLink` | The link between Mac and iPhone, with its tests |
| `Mobile/` | The iPhone app, its widget and UI tests |
| `Tests/MochiSquadTests`, `Tests/python` | Swift and Python tests |
