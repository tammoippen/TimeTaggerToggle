# Plan: API token in the Keychain, signed with a self-signed certificate

Status: planned, not started. Delete this file once it is implemented.

## Goal

Store the API token in the macOS Keychain instead of UserDefaults (where it is
plain text in `~/Library/Preferences/local.timetaggertoggl.plist`), without a
password prompt after every rebuild.

## Why code signing matters

The Keychain lets an app read its own items without a prompt only if the app's
code signature matches the one that created the item (its *designated
requirement*). Our builds are ad-hoc signed, and the designated requirement of
an ad-hoc signature is the hash of the binary:

```
$ codesign -d -r- build/debug/TimeTaggerToggl.app
# designated => cdhash H"9819f806…"
```

So every rebuild looks like a new app and macOS asks for the login password.
Signed with a self-signed certificate, the requirement becomes stable:

```
designated => identifier "local.timetaggertoggl" and certificate leaf = H"…"
```

## Verified facts (2026-12-07, in a throwaway keychain)

- `/usr/bin/openssl` (LibreSSL) creates a certificate and `.p12` that
  `security import` accepts. Homebrew's OpenSSL 3 does not: its `.p12` fails
  with "MAC verification failed" (it would need `-legacy`).
- `codesign` signs with the self-signed certificate although it is shown as
  "not trusted"; no "Always Trust" step is needed.
- Two different builds signed with it have the same designated requirement.

Commands used:

```sh
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -subj "/CN=TimeTaggerToggl Development" \
  -addext "basicConstraints=critical,CA:false" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning" \
  -keyout key.pem -out cert.pem
/usr/bin/openssl pkcs12 -export -inkey key.pem -in cert.pem \
  -name "TimeTaggerToggl Development" -passout pass:tmp -out cert.p12
security import cert.p12 -k ~/Library/Keychains/login.keychain-db -P tmp -T /usr/bin/codesign
codesign --force --sign "TimeTaggerToggl Development" build/debug/TimeTaggerToggl.app
```

## Steps (one commit each)

### 1. `build: sign with a self-signed identity when available`

- Makefile: sign with the certificate if the keychain has it, else ad-hoc, so
  CI and developers without a certificate can still build (they just get the
  prompt). Overridable, e.g. `make SIGN_IDENTITY=-`.

  ```make
  CERT_NAME     := TimeTaggerToggl Development
  SIGN_IDENTITY ?= $(shell security find-identity -p codesigning | grep -q '"$(CERT_NAME)"' && echo "$(CERT_NAME)" || echo -)
  ```

- `codesign --force --sign "$(SIGN_IDENTITY)"` in `app`, and print which
  identity was used.
- New target `make signing-cert`: runs the commands above in a temporary
  directory, imports into the login keychain, deletes the temporary files (the
  private key then exists only in the keychain), and refuses to run if the
  certificate already exists.

### 2. `feat: store the API token in the keychain`

- `Keychain` helper (Security framework): one generic password item, service
  `local.timetaggertoggl`, account `apiToken`; read, save (add or update),
  delete.
- Settings: the token field edits a draft in `AppState` (no `@State`, see
  README) and is saved to the keychain on "Done"; an empty field deletes it.
- `Config.client(...)` takes the token as a parameter, so tests keep using
  fake values and never touch the real keychain.
- One-time migration on launch: move a token found in UserDefaults into the
  keychain and remove it from UserDefaults.
- README: remove the "token sits unencrypted" note.

### 3. `docs: add code signing guide for developers`

New `docs/code-signing.md`, linked from the README:

- **Why**: the keychain trusts apps by signature; ad-hoc signatures change with
  every build.
- **Set up, option A**: `make signing-cert` (may ask for the login password).
- **Set up, option B (manual)**: Keychain Access
  (`/System/Library/CoreServices/Applications/` on recent macOS) → Certificate
  Assistant → Create a Certificate → name "TimeTaggerToggl Development",
  Identity Type "Self-Signed Root", Certificate Type "Code Signing". Tick "Let
  me override defaults" for a longer validity; the default is one year.
- **Check**: `security find-identity -p codesigning` lists it; after
  `make app`, `codesign -d -r- build/debug/TimeTaggerToggl.app` shows
  `certificate leaf = H"…"`.
- **First run**: macOS asks once for keychain access ("Always Allow");
  `codesign` may ask once for the private key ("Always Allow").
- **Renew or remove**: an expired certificate cannot sign; recreating it means
  one more keychain prompt. Remove with
  `security delete-identity -c "TimeTaggerToggl Development"`.
- **Without a certificate**: builds fall back to ad-hoc signing and work, with
  a keychain prompt after every rebuild.
- **Security**: every developer creates their own certificate; never commit or
  share the private key or `.p12` (anyone holding it can sign as you). The
  certificate only helps on your own machine; it does not satisfy Gatekeeper,
  distribution needs a paid Developer ID and notarization.

## Open decisions

1. Certificate name: per project ("TimeTaggerToggl Development", proposed) or a
   generic personal one reused across projects.
2. `make signing-cert` target (proposed) or manual steps in the docs only.
3. Migrate the existing token automatically (proposed) or paste it once.
