# TimeTaggerToggle

A small macOS menu bar app for [TimeTagger](https://timetagger.app) ([github](https://github.com/almarklein/timetagger)):

![screenshot](img/screenshot.png)

- start a recording (with `#tags` in the description) and stop it; typing `#`
  suggests tags used in the last 90 days
- see the elapsed time in the menu bar, plus the description in the popover
- open the TimeTagger web app
- configure the server URL and API token

## Requirements

- macOS 15 or later
- Swift 6 toolchain; the Xcode Command Line Tools are enough (`xcode-select --install`)
- Xcode 26 or later (installed, not opened), only for `make release`: its `actool`
  compiles the icon's dark variant for macOS 26+. Without it, `make app CONFIG=release`
  builds the same app with only the plain icon.
- Docker, only for the local test server

## Install

Download the zip from the [latest release](../../releases/latest) and follow
the steps in its notes: the app is not notarized, so macOS blocks it until you
allow it once per version.

Or build it yourself:

```sh
make release
cp -R build/release/TimeTaggerToggle.app /Applications/
open /Applications/TimeTaggerToggle.app
```

Click the stopwatch in the menu bar, open the settings (gear icon) and enter:

- **Server URL**: `https://timetagger.app/`, or for a self-hosted server usually
  `https://your-host/timetagger/`
- **API token**: from the web app's *Account* page

## Development

Run `make` to list all targets:

| Target                  | What it does                                          |
| ----------------------- | ----------------------------------------------------- |
| `make build`            | compile (`CONFIG=release` for an optimized build)     |
| `make run`              | build the debug app bundle and (re)launch it          |
| `make test`             | unit tests                                            |
| `make test-integration` | integration tests against the local Docker server     |
| `make release`          | optimized, ad-hoc signed app in `build/release/` (needs Xcode 26+) |
| `make dist`             | `release`, zipped as `build/TimeTaggerToggle-<version>.zip` (`VERSION=x.y.z`) |
| `make format`           | format sources with `swift format`                    |
| `make lint`             | check formatting and style rules, fails on findings   |
| `make style`            | `format`, then `lint`                                 |
| `make docker-up`        | start TimeTagger on `http://localhost:8080/timetagger/` (login `test` / `test`) |
| `make docker-token`     | print an API token for that server                    |
| `make docker-down`      | stop the server; its data is discarded                |

To try the app against the local server, run `make docker-up run`, then set the
server URL to `http://localhost:8080/timetagger/` and paste the output of
`make docker-token` as the token.

## Release

Push a tag with the version, for example:

```sh
git tag v1.0.0
git push origin v1.0.0
```

The [release workflow](.github/workflows/release.yml) then runs the unit tests and
`make dist VERSION=1.0.0` on GitHub, and creates the release with the zip. Its notes
are [the install steps](.github/release-notes.md), followed by the changes since the
last release.

Or create the release on GitHub, in the web UI or with `gh release create v1.0.0`;
that pushes the tag too. The workflow then adds the zip to it and puts the install
steps before the notes written there. The zip appears about a minute later.

## Notes

- The API token is stored in the login keychain (item `io.tammo.timetaggertoggle`),
  the server URL in UserDefaults. The keychain lets only the build that saved the
  token read it without asking, so after every update or rebuild macOS asks once
  for your login password; choose *Always Allow*. Only signing with an
  Apple-issued certificate avoids that: without a Team ID the keychain ties the
  item to the binary's hash, so a self-signed certificate does not help.
- The code avoids SwiftUI's `@State`: in current SDKs it is a macro whose plugin
  ships only with Xcode. For the same reason, `make test` points the compiler to
  the Swift Testing macro plugin explicitly.

## AI disclaimer

Most of the code in this repository was written by an AI coding assistant
([Claude Code](https://claude.com/claude-code)) under the direction of the
maintainer, and checked with the unit and integration tests in this repository.
Review it before you rely on it; like the rest of the project, it comes without
any warranty.

## License

[MIT](LICENSE)

The app icon and menu bar icon use the "stopwatch" icon from [Tabler Icons](https://tabler.io/icons)
by Paweł Kuna, also under the MIT License (see `Resources/LICENSE-tabler-icons`).
