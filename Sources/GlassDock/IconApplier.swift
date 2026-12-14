import AppKit
import Foundation

struct ApplySummary: Sendable {
    let succeeded: Int
    let failedApps: [String]
}

@MainActor
final class IconApplier {
    static let shared = IconApplier()
    private init() {}

    func apply(items: [DockAppItem], restartDock: Bool) -> ApplySummary {
        var succeeded = 0
        var failed: [String] = []

        for item in items where item.isSelected {
            guard let rendered = GlassIconRenderer.renderIcon(for: item, outputSize: 1024) else {
                failed.append(item.name)
                continue
            }

            let ok = NSWorkspace.shared.setIcon(rendered, forFile: item.appURL.path, options: [])
            if ok {
                item.hasCustomIconApplied = true
                succeeded += 1
            } else {
                failed.append(item.name)
            }
        }

        if restartDock && succeeded > 0 {
            self.restartDock()
        }

        return ApplySummary(succeeded: succeeded, failedApps: failed)
    }

    func restore(items: [DockAppItem], restartDock: Bool) -> ApplySummary {
        var succeeded = 0
        var failed: [String] = []

        for item in items where item.isSelected {
            let ok = NSWorkspace.shared.setIcon(nil, forFile: item.appURL.path, options: [])
            if ok {
                item.hasCustomIconApplied = false
                succeeded += 1
            } else {
                failed.append(item.name)
            }
        }

        if restartDock && succeeded > 0 {
            self.restartDock()
        }

        return ApplySummary(succeeded: succeeded, failedApps: failed)
    }

    func restartDock() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        task.arguments = ["Dock"]
        try? task.run()
    }
}
