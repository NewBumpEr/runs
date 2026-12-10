//
//  ServersSettings.swift
//  Servers
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import AppKit
import SwiftUI

enum ServersAppearance: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: Self { self }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var resolved: ColorScheme {
        switch self {
        case .system:
            return NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .dark : .light
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }
}

struct ServersSettings: View {
    @Bindable var monitor: ServerMonitor
    let loginItem: LoginItem
    @Binding var appearance: ServersAppearance
    @Binding var showProcessIDs: Bool
    @Binding var showSystemServers: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Picker("Appearance", selection: $appearance) {
                ForEach(ServersAppearance.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)

            Divider()

            Picker("Refresh interval", selection: $monitor.refreshInterval) {
                ForEach(ServerMonitor.refreshIntervals, id: \.self) { interval in
                    Text("\(interval) seconds").tag(interval)
                }
            }
            .pickerStyle(.menu)

            Toggle("Show process IDs", isOn: $showProcessIDs)
            Toggle("Show system servers", isOn: $showSystemServers)

            Divider()

            Toggle("Open at login", isOn: Binding(get: { loginItem.opensAtLogin }, set: loginItem.setEnabled))
            if loginItem.needsApproval {
                Text("Allow Runs in Login Items to finish enabling automatic launch.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Open System Settings", action: loginItem.openSystemSettings)
            }
            if let error = loginItem.error {
                NoticeRow(icon: "exclamationmark.circle", message: error)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .runsCard()
        .onAppear(perform: loginItem.refresh)
    }
}
