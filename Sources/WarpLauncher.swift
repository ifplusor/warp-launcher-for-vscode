// SPDX-FileCopyrightText: 2026 James Yean
// SPDX-License-Identifier: BSD-3-Clause

import Cocoa

// MARK: - Helpers

func shell(_ cmd: String, _ args: String...) {
    let task = Process()
    task.launchPath = cmd
    task.arguments = args
    task.launch()
}

// MARK: - Tab config generation

let warpTabConfigsDir = NSHomeDirectory() + "/.warp/tab_configs"

/// Escape a string for a TOML basic string ("...").
func tomlString(_ s: String) -> String {
    let escaped = s
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
    return "\"\(escaped)\""
}

/// Write a temporary Warp tab config and open it via `warp://tab_config/`.
/// The config self-destructs as its first command.
func launchViaTabConfig(_ dir: String, _ command: [String]) {
    let pid = ProcessInfo.processInfo.processIdentifier
    let configName = "_vscode_\(pid)"
    let configPath = "\(warpTabConfigsDir)/\(configName).toml"

    // Clean up stale configs from previous runs
    if let files = try? FileManager.default.contentsOfDirectory(atPath: warpTabConfigsDir) {
        for f in files where f.hasPrefix("_vscode_") && f != "\(configName).toml" {
            try? FileManager.default.removeItem(atPath: "\(warpTabConfigsDir)/\(f)")
        }
    }

    // Build the shell command, single-quoting arguments that contain special chars
    let specials = CharacterSet(charactersIn: " \t\n$\\'\"`*?[]{}|&;()<>~!#%")
    let shellCmd = command.map { arg -> String in
        guard arg.rangeOfCharacter(from: specials) != nil else { return arg }
        return "'\(arg.replacingOccurrences(of: "'", with: "'\\''"))'"
    }.joined(separator: " ")

    let config = """
    name = "VSCode Debug"

    [[panes]]
    id = "main"
    type = "terminal"
    directory = "\(dir)"
    commands = [
        \(tomlString("rm \(configPath)")),
        \(tomlString(shellCmd)),
    ]

    [params]
    """

    try? config.write(toFile: configPath, atomically: true, encoding: .utf8)
    shell("/usr/bin/open", "warp://tab_config/\(configName)")
}

// MARK: - Warp terminal fallback (Cmd+Shift+C)

func openWarpInDir(_ directory: String?) {
    if let dir = directory {
        let encoded = dir.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? dir
        shell("/usr/bin/open", "warp://action/new_tab?path=\(encoded)")
    } else {
        shell("/usr/bin/open", "-a", "Warp")
    }
}

// MARK: - Arg parsing

func isDebuggerMode(_ args: [String]) -> Bool {
    args.contains { $0.hasPrefix("--working-directory=") || $0 == "-e" }
}

func isDir(_ path: String) -> Bool {
    var flag: ObjCBool = false
    return FileManager.default.fileExists(atPath: path, isDirectory: &flag) && flag.boolValue
}

func handleDebugger(_ args: [String]) {
    var dir = NSHomeDirectory()
    var cmdParts: [String] = []
    var inCmd = false

    for arg in args {
        if inCmd {
            cmdParts.append(arg)
            continue
        }
        switch arg {
        case "-e": inCmd = true
        case let a where a.hasPrefix("--working-directory="):
            dir = String(a.dropFirst("--working-directory=".count))
        default: break
        }
    }

    if !cmdParts.isEmpty {
        launchViaTabConfig(dir, cmdParts)
    } else {
        openWarpInDir(dir)
    }
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {
    var handled = false
    let cliArgs: [String]

    init(cliArgs: [String]) { self.cliArgs = cliArgs }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if handled { return }

        if isDebuggerMode(cliArgs) {
            handleDebugger(cliArgs)
            handled = true
            NSApp.terminate(nil)
            return
        }

        // Fallback: first positional arg as directory, or HOME
        let cwd = cliArgs.first.flatMap { isDir($0) ? $0 : nil } ?? NSHomeDirectory()
        openWarpInDir(cwd)
        handled = true
        NSApp.terminate(nil)
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        // In debugger mode, `open` sometimes forwards CLI args as file events;
        // let didFinishLaunching handle it instead.
        if isDebuggerMode(cliArgs) { return }

        handled = true
        let dirs = filenames.filter { isDir($0) }
        openWarpInDir(dirs.first ?? NSHomeDirectory())
        sender.reply(toOpenOrPrint: .success)
        NSApp.terminate(nil)
    }
}

// MARK: - Entry

let cliArgs = Array(CommandLine.arguments.dropFirst())

let delegate = AppDelegate(cliArgs: cliArgs)
NSApplication.shared.delegate = delegate
_ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
