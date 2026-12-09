import AppKit
import NextUpCore

let selfCheck = CommandLine.arguments.contains("--self-check")

// Outside the bundle macOS has no usage text to show for a permission (menubar-app R5).
if Bundle.main.bundleIdentifier == nil && !selfCheck {
    FileHandle.standardError.write(Data("NextUp: run build/NextUp.app (scripts/build-app.sh), or pass --self-check\n".utf8))
    exit(64)
}

let app = NSApplication.shared

// `--preview-panel`: one sample panel through the real alert path, no EventKit; quits once it closes (meeting-alerts R36).
if CommandLine.arguments.contains("--preview-panel") {
    let start = Date().addingTimeInterval(65)
    let clock = DateFormatter()
    clock.timeStyle = .short
    let sample = Alert(id: "preview", fireDate: start.addingTimeInterval(-60), title: "Design sync",
                       url: URL(string: "https://meet.google.com/abc-defg-hij")!, start: start,
                       end: start.addingTimeInterval(3600),
                       timeRange: clock.string(from: start) + " – " + clock.string(from: start.addingTimeInterval(3600)))
    let alerts = MeetingAlerts()
    alerts.update([sample], now: Date())
    var shown = false
    let watch = Timer(timeInterval: 1, repeats: true) { _ in
        MainActor.assumeIsolated {
            let open = app.windows.contains { $0 is MeetingPanel && $0.isVisible }
            if shown && !open { app.terminate(nil) }
            shown = shown || open
            alerts.update([sample], now: Date())
        }
    }
    RunLoop.main.add(watch, forMode: .common)
    app.setActivationPolicy(.accessory)
    app.run()
}

let delegate = AppDelegate(selfCheck: selfCheck)
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
