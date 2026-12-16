import AppKit
import CryptoKit
import Darwin
import Foundation
import UniformTypeIdentifiers

// A custom Finder icon is stored in Icon\r's resource fork, with this flag on the app.
func attribute(_ path: String, _ name: String) -> Data? {
    let n = getxattr(path, name, nil, 0, 0, 0)
    guard n > 0 else { return nil }
    var data = Data(count: n)
    let got = data.withUnsafeMutableBytes { getxattr(path, name, $0.baseAddress, n, 0, 0) }
    return got == n ? data : nil
}
func hasCustomIcon(_ path: String) -> Bool {
    guard let info = attribute(path, "com.apple.FinderInfo"), info.count >= 10 else { return false }
    return info[8] & 0x04 != 0
}
func iconHash(_ path: String) -> String? {
    guard let data = attribute(path + "/Icon\r", "com.apple.ResourceFork") else { return nil }
    return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}
func renderIcon(_ path: String) throws -> NSImage {
    guard let logo = NSImage(contentsOfFile: path) else { throw Problem("Could not read the installer icon at:\n\(path)") }
    let image = NSImage(size: NSSize(width: 1024, height: 1024))
    image.lockFocus()
    NSColor.clear.setFill()
    NSRect(x: 0, y: 0, width: 1024, height: 1024).fill()
    NSColor(calibratedWhite: 0.10, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 68, y: 68, width: 888, height: 888), xRadius: 200, yRadius: 200).fill()
    logo.draw(in: NSRect(x: 190, y: 190, width: 644, height: 644), from: .zero, operation: .sourceOver, fraction: 1)
    image.unlockFocus()
    return image
}
struct Problem: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
func toggle(_ path: String, source: String) throws -> String {
    let path = URL(fileURLWithPath: path).standardizedFileURL.path
    guard path.hasSuffix(".app"), Bundle(path: path) != nil else { throw Problem("MATLAB application not found at:\n\(path)") }
    let stateDir = ProcessInfo.processInfo.environment["MATLAB_ICON_TOGGLE_STATE_DIR"].map { URL(fileURLWithPath: $0, isDirectory: true) } ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/MATLAB Icon Toggle", isDirectory: true)
    let key = SHA256.hash(data: Data(path.utf8)).map { String(format: "%02x", $0) }.joined()
    let state = stateDir.appendingPathComponent(key)
    if hasCustomIcon(path) {
        guard let previous = try? String(contentsOf: state, encoding: .utf8), let current = iconHash(path), previous == current else {
            throw Problem("MATLAB already has a custom icon that this app did not install (or that has changed). Remove it in Finder's Get Info window before using this toggle.")
        }
        guard NSWorkspace.shared.setIcon(nil, forFile: path, options: []) else { throw Problem("Could not restore the default icon. Check access to the MATLAB app.") }
        try? FileManager.default.removeItem(at: state)
        return "Restored MATLAB’s default icon."
    }
    let icon = try renderIcon(source)
    guard NSWorkspace.shared.setIcon(icon, forFile: path, options: []) else { throw Problem("Could not set the dark icon. Check access to the MATLAB app.") }
    guard let hash = iconHash(path) else {
        _ = NSWorkspace.shared.setIcon(nil, forFile: path, options: [])
        throw Problem("Could not verify the custom icon; the change was reverted.")
    }
    do {
        try FileManager.default.createDirectory(at: stateDir, withIntermediateDirectories: true)
        try hash.write(to: state, atomically: true, encoding: .utf8)
    } catch {
        _ = NSWorkspace.shared.setIcon(nil, forFile: path, options: [])
        throw Problem("Could not save icon state; the change was reverted: \(error.localizedDescription)")
    }
    return "Set MATLAB’s dark icon."
}
let args = Array(CommandLine.arguments.dropFirst())
let cli = args.first == "--cli"
let application: NSApplication? = cli ? nil : NSApplication.shared
application?.setActivationPolicy(.accessory)
let target: String
if cli {
    guard args.count > 1 else { fputs("Usage: MATLAB Icon Toggle --cli MATLAB.app [installer.icns]\n", stderr); exit(2) }
    target = args[1]
} else {
    let candidates = (try? FileManager.default.contentsOfDirectory(atPath: "/Applications"))?.filter { $0.hasPrefix("MATLAB_R") && $0.hasSuffix(".app") }.sorted() ?? []
    if candidates.count == 1 {
        target = "/Applications/" + candidates[0]
    } else {
        application?.activate(ignoringOtherApps: true)
        let panel = NSOpenPanel()
        panel.message = "Select the MATLAB application to toggle."
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        guard panel.runModal() == .OK, let selected = panel.url else { exit(0) }
        target = selected.path
    }
}
let source = cli && args.count > 2 ? args[2] : Bundle.main.resourcePath! + "/installer.icns"
do {
    let result = try toggle(target, source: source)
    if cli { print(result) }
    else {
        application?.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = result
        alert.informativeText = "Finder and the Dock may take a moment to refresh. Run this app again to switch back."
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
} catch {
    if cli { fputs("Error: \(error.localizedDescription)\n", stderr); exit(1) }
    application?.activate(ignoringOtherApps: true)
    let alert = NSAlert(error: error)
    alert.runModal()
    exit(1)
}
