import AppKit

/// App names to offer in settings pickers. Running apps come first so a pin is
/// easy to add for something already on screen.
enum InstalledApps {
    static func names() -> [String] {
        var names: [String] = []
        var seen: Set<String> = []
        func add(_ name: String) {
            guard !name.isEmpty, seen.insert(name).inserted else { return }
            names.append(name)
        }
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            if let name = app.localizedName { add(name) }
        }
        let folders = [
            "/Applications",
            "/System/Applications",
            "/System/Applications/Utilities",
            "(NSHomeDirectory())/Applications"
        ]
        for folder in folders {
            let contents = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
            for entry in contents where entry.hasSuffix(".app") {
                add(String(entry.dropLast(4)))
            }
        }
        return names
    }
}
