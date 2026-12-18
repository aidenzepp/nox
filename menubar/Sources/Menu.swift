// The menu bar item. It draws the menu; the Faber program (nox) owns
// the times and the schedule, and the helper does the switching.

import AppKit
import ServiceManagement

/// A menu row holding a label and a macOS time field, placed by hand so it
/// has a fixed size inside the menu.
private func timeRow(_ title: String, _ picker: NSDatePicker) -> NSMenuItem {
    picker.datePickerStyle = .textFieldAndStepper
    picker.datePickerElements = .hourMinute
    picker.sizeToFit()

    let label = NSTextField(labelWithString: title)
    label.font = .menuFont(ofSize: 0)
    label.sizeToFit()

    let row = NSView(frame: NSRect(x: 0, y: 0, width: 230, height: 30))
    label.setFrameOrigin(NSPoint(x: 14, y: (row.frame.height - label.frame.height) / 2))
    picker.setFrameOrigin(NSPoint(x: row.frame.width - 14 - picker.frame.width,
                                  y: (row.frame.height - picker.frame.height) / 2))
    row.addSubview(label)
    row.addSubview(picker)

    let item = NSMenuItem()
    item.view = row
    return item
}

/// "07:05" as a date today, and back.
private let clock: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.defaultDate = Date()
    f.dateFormat = "HH:mm"
    return f
}()

final class MenuController: NSObject, NSMenuDelegate {
    let menu = NSMenu()
    let dayPicker = NSDatePicker()
    let nightPicker = NSDatePicker()

    private let support: URL
    private let plist: URL
    /// The times as last saved, to tell whether a picker was changed.
    private var loaded = (night: "", day: "")

    init(support: URL, plist: URL) {
        self.support = support
        self.plist = plist
        super.init()
        menu.delegate = self
        menu.autoenablesItems = false
        for picker in [dayPicker, nightPicker] {
            picker.target = self
            picker.action = #selector(save)
        }
    }

    /// Runs one of the installed programs and returns its exit code and output.
    private func run(_ program: String, _ arguments: [String]) -> (status: Int32, output: String) {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = support.appendingPathComponent("bin/\(program)")
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return (-1, "\(program): \(error.localizedDescription)") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func report(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Nox"
        alert.informativeText = message
        NSApp.activate()
        alert.runModal()
    }

    private func button(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let times = run("nox", ["times"]).output.split(separator: " ").map(String.init)
        loaded = times.count == 2 ? (times[0], times[1]) : ("", "")

        menu.removeAllItems()
        menu.addItem(button("Switch to Day now", #selector(switchDay)))
        menu.addItem(button("Switch to Night now", #selector(switchNight)))
        menu.addItem(.separator())
        if let night = clock.date(from: loaded.night), let day = clock.date(from: loaded.day) {
            dayPicker.dateValue = day
            nightPicker.dateValue = night
            menu.addItem(timeRow("Day starts", dayPicker))
            menu.addItem(timeRow("Night starts", nightPicker))
        } else {
            menu.addItem(.sectionHeader(title: "Times unavailable: rebuild"))
        }
        menu.addItem(.separator())
        let schedule = button("Run on schedule", #selector(toggleSchedule))
        schedule.state = isScheduled ? .on : .off
        menu.addItem(schedule)
        let login = button("Start at login", #selector(toggleLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    /// Saves as soon as a time field changes.
    @objc private func save() {
        guard !loaded.night.isEmpty else { return }
        let night = clock.string(from: nightPicker.dateValue)
        let day = clock.string(from: dayPicker.dateValue)
        guard (night, day) != (loaded.night, loaded.day) else { return }
        let result = run("nox", ["set", night, day])
        guard result.status == 0 else {
            // Leave the menu first, so the message can be read.
            menu.cancelTracking()
            DispatchQueue.main.async { self.report(result.output) }
            return
        }
        loaded = (night, day)
    }

    private func switchTo(_ mode: String) {
        let result = run("nox-helper", [mode])
        if result.status != 0 { report(result.output) }
    }

    /// The launchd job's file is there exactly while the schedule is on.
    private var isScheduled: Bool { FileManager.default.fileExists(atPath: plist.path) }

    @objc private func toggleSchedule() {
        // launchd reads jobs from here; a new account may not have it yet.
        try? FileManager.default.createDirectory(at: plist.deletingLastPathComponent(), withIntermediateDirectories: true)
        let result = run("nox", [isScheduled ? "uninstall" : "install"])
        if result.status != 0 { report(result.output) }
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            report("Could not change Start at login: \(error.localizedDescription)")
        }
    }

    @objc private func switchDay() { switchTo("day") }
    @objc private func switchNight() { switchTo("night") }
}
