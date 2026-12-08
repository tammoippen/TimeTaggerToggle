## Install

Needs macOS 15 or later, on Apple silicon or Intel.

1. Download `TimeTaggerToggle-<version>.zip` below and unzip it.
2. Move `TimeTaggerToggle.app` to your Applications folder.
3. Open it. macOS refuses with *"TimeTaggerToggle" Not Opened*; click **Done**.
4. Open **System Settings → Privacy & Security**, scroll down to **Security**,
   click **Open Anyway** next to *"TimeTaggerToggle" was blocked…* and confirm
   with your password or Touch ID.

Instead of steps 3 and 4, you can run this in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/TimeTaggerToggle.app
```

The app lives in the menu bar (stopwatch icon) and has no Dock icon. Open its
settings (gear icon) and enter your server URL and API token.

**After each update**, steps 3 and 4 are needed again. On the first launch,
macOS also asks for your login password to let the app read the API token from
the keychain; choose **Always Allow**.

### Why?

The app is not signed with an Apple Developer ID and not notarized by Apple,
which needs a paid Apple Developer Program membership. It only has an ad-hoc
signature, so macOS cannot tell who made a downloaded copy and blocks it until
you allow it.

The keychain lets only the build that saved the token read it without asking.
Without a Developer ID, a build is identified by the hash of its binary, which
changes with every release.

If you prefer not to run a downloaded binary, build the app from source as
described in the README.
