// Switches the Mac between Day (light appearance, color filters off) and Night
// (dark appearance, color filters on): `nox-helper day|night|get`.
//
// There is no public API for either without prompting for permission, so it
// calls private ones. A macOS update may remove them; the helper then says so
// and exits with an error.

import Foundation

private typealias GetBool = @convention(c) () -> Bool
private typealias SetBool = @convention(c) (Bool) -> Void
private typealias GetEnabled = @convention(c) (Int32) -> Bool
private typealias SetEnabled = @convention(c) (Int32, Bool) -> Void
private typealias Reload = @convention(c) (Int32) -> Void

/// The "system display filter" category, set in System Settings.
private let systemFilter: Int32 = 1
/// Tells the accessibility daemon to apply display filters.
private let displayFilters: Int32 = 8

private func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

private func load<T>(_ framework: String, _ symbol: String, as type: T.Type) -> T {
    guard let library = dlopen(framework, RTLD_NOW), let address = dlsym(library, symbol) else {
        fail("\(symbol) is not available on this version of macOS")
    }
    return unsafeBitCast(address, to: type)
}

private let mediaAccessibility = "/System/Library/Frameworks/MediaAccessibility.framework/MediaAccessibility"
private let universalAccess = "/System/Library/PrivateFrameworks/UniversalAccess.framework/UniversalAccess"
private let skyLight = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"

private let filtersOn = load(mediaAccessibility, "MADisplayFilterPrefGetCategoryEnabled", as: GetEnabled.self)
private let isDark = load(skyLight, "SLSGetAppearanceThemeLegacy", as: GetBool.self)

let command = CommandLine.arguments.dropFirst().first
switch command {
case "get":
    print("appearance \(isDark() ? "dark" : "light"), filters \(filtersOn(systemFilter) ? "on" : "off")")
case "day", "night":
    let night = command == "night"
    load(skyLight, "SLSSetAppearanceThemeLegacy", as: SetBool.self)(night)
    load(mediaAccessibility, "MADisplayFilterPrefSetCategoryEnabled", as: SetEnabled.self)(systemFilter, night)
    load(universalAccess, "_UniversalAccessDStart", as: Reload.self)(displayFilters)
    // The appearance change is applied a moment later.
    usleep(500_000)
    if filtersOn(systemFilter) != night { fail("macOS did not keep the filter setting") }
    if isDark() != night { fail("macOS did not keep the appearance setting") }
default:
    fail("usage: nox-helper day|night|get")
}
