# Install

Run this on the user's Mac. It downloads about 3.1 GB, verifies it, installs the app in `~/Applications` and opens it.

```sh
curl -fsSL https://raw.githubusercontent.com/gar0falo/Opera/main/install.sh | bash
```

- It needs network access to github.com and raw.githubusercontent.com, write access to the home folder, and permission to open an app. Run it outside any sandbox that blocks these.
- It uses only tools built into macOS. Don't install anything else and don't use git, python3, Homebrew or sudo.
- Allow at least 15 minutes, or run it in the background. If it is interrupted, run the same command again and it resumes.
- It is done when it prints `Running.` The app opens on a start screen and waits there. Tell the user to choose how to begin, that Tab hides or shows the controls, and that Command-Q quits.

## Other commands

Add `status`, `stop` or `uninstall` at the end:

```sh
curl -fsSL https://raw.githubusercontent.com/gar0falo/Opera/main/install.sh | bash -s -- status
```

Ask the user before running `uninstall`. To open the app again later, run the install command again.

## Troubleshooting

- Download failed: check the connection and run the command again.
- Not enough disk space: ask the user to free space, then run it again.
- Google Chrome is needed: ask the user to install it, then run it again.
- The app already exists: ask the user before removing that copy.
- Stuck loading, blank window or an error: run `stop`, ask the user to close other heavy apps and update Chrome, then run the install command again.
- No sound: check the Mac's volume and output in System Settings > Sound.
- A notification says the app was prevented from modifying apps: this is harmless. Don't grant App Management access.
- macOS blocks the app: tell the user what the message says. Don't change security settings.
