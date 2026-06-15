# Warp Launcher for VSCode

A macOS `.app` bundle that masquerades as **Ghostty.app**, so VSCode
launches [Warp](https://warp.dev) instead — both for the **Python debugger
external terminal** and for **Cmd+Shift+C** (open external terminal).

## Why?

VSCode's debugger supports Ghostty but not Warp as an external terminal.
This project provides a Ghostty-shaped `.app` that forwards everything to Warp.

## How it works

| VSCode mode | Actual `open` command                                               | Handling                                                |
| ----------- | ------------------------------------------------------------------- | ------------------------------------------------------- |
| Debugger    | `open -na Ghostty.app --args --working-directory=... -e python ...` | Parsed from CLI args → Warp via tab config              |
| Cmd+Shift+C | `open -a Ghostty.app /some/dir`                                     | Received via Apple Events (`odoc`) → Warp `warp://` URL |

The app is a minimal Swift Cocoa binary (~100 KB) with zero dependencies beyond macOS.
It writes a temporary [Warp tab config](https://docs.warp.dev/terminal/windows/tab-configs/)
and opens it via `warp://tab_config/` — no AppleScript, no Accessibility permissions required.

## Requirements

- macOS 13+
- [Warp](https://warp.dev) installed
- Xcode Command Line Tools (`xcode-select --install`)

## Quick start

```bash
git clone https://github.com/ifplusor/warp-launcher-for-vscode.git
cd warp-launcher-for-vscode
make install
```

## VSCode configuration

Set in `settings.json`:

```json
{
    "terminal.external.osxExec": "Ghostty.app"
}
```

In your `launch.json`:

```json
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "Python Debugger",
            "type": "debugpy",
            "request": "launch",
            "program": "${file}",
            "console": "externalTerminal"
        }
    ]
}
```

## How to test manually

```bash
# Debugger mode
open -na Ghostty.app --args --working-directory=/tmp --wait-after-command=true -e echo hello

# Cmd+Shift+C mode
open -a Ghostty.app /tmp
```

## Project structure

```text
Sources/
    WarpLauncher.swift    # Swift Cocoa app
Resources/
    Info.plist            # macOS bundle metadata (CFBundleName = "Ghostty")
scripts/
    package.sh            # Assemble .app bundle from compiled binary
Makefile                  # Compile (swiftc), build, install, clean
```

## License

BSD 3-Clause License — see [LICENSE](LICENSE)
