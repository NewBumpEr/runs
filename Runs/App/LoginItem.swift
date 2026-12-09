import ServiceManagement
import SwiftUI

@MainActor
@Observable
final class LoginItem {
    private(set) var status = SMAppService.mainApp.status
    private(set) var error: String?

    var opensAtLogin: Bool { status == .enabled || status == .requiresApproval }
    var needsApproval: Bool { status == .requiresApproval }

    func refresh() {
        status = SMAppService.mainApp.status
    }

    func setEnabled(_ enabled: Bool) {
        error = nil
        let service = SMAppService.mainApp
        refresh()
        guard enabled != opensAtLogin else { return }

        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            self.error = error.localizedDescription
        }
        refresh()
        if enabled == opensAtLogin {
            error = nil
        } else if error == nil {
            error = "macOS didn’t apply the change. Check Login Items in System Settings and try again."
        }
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}

@MainActor
final class RunsLaunchDelegate: NSObject, NSApplicationDelegate {
    let loginItem = LoginItem()
    private var welcomeWindow: NSWindow?
    private let welcomeKey = "hasCompletedWelcome"

    func applicationDidFinishLaunching(_ notification: Notification) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: welcomeKey), !loginItem.opensAtLogin else { return }

        // The disk image is read-only and can be ejected after installation.
        let volume = try? Bundle.main.bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey])
        guard volume?.volumeIsReadOnly != true else { return }

        let content = LoginWelcome(loginItem: loginItem) { [weak self] in
            guard let self else { return }
            defaults.set(true, forKey: welcomeKey)
            welcomeWindow?.close()
            welcomeWindow = nil
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.styleMask = [.titled, .fullSizeContentView]
        window.title = "Welcome to Runs"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.center()
        welcomeWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        loginItem.refresh()
    }
}

private struct LoginWelcome: View {
    let loginItem: LoginItem
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 76, height: 76)
                .accessibilityHidden(true)
            Text("Welcome to Runs")
                .font(.system(size: 28, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 12)
            Text("Keep your local servers one click away. Open Runs in the menu bar whenever you log in to your Mac.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 9)

            if loginItem.needsApproval {
                Text("Allow Runs in Login Items in System Settings to finish setup.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            } else if let error = loginItem.error {
                NoticeRow(icon: "exclamationmark.circle", message: "Couldn’t open at login. \(error)")
                    .padding(.top, 12)
            }

            HStack(spacing: 10) {
                Button(loginItem.opensAtLogin ? "Done" : "Not Now", action: finish)
                    .keyboardShortcut(.cancelAction)
                Button(loginItem.needsApproval ? "Open System Settings" : "Open at Login") {
                    if loginItem.needsApproval {
                        loginItem.openSystemSettings()
                        finish()
                    } else {
                        loginItem.setEnabled(true)
                        if loginItem.status == .enabled { finish() }
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
            .padding(.top, 24)
            Text("You can change this anytime in Runs Settings.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 14)
        }
        .padding(32)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
