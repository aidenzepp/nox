import AppKit

let home = FileManager.default.homeDirectoryForCurrentUser
let controller = MenuController(
    support: home.appendingPathComponent("Library/Application Support/nox"),
    plist: home.appendingPathComponent("Library/LaunchAgents/local.nox.plist"))

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
status.button?.image = NSImage(systemSymbolName: "circle.lefthalf.filled", accessibilityDescription: "Nox")
status.menu = controller.menu

app.run()
