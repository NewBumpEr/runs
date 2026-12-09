//
//  RunsMenuBar.swift
//  Runs
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import SwiftUI

struct RunsMenuBar: Scene {
    let monitor: ServerMonitor
    let loginItem: LoginItem
    @AppStorage("servers.appearance") private var appearance = ServersAppearance.system

    var body: some Scene {
        MenuBarExtra {
            ServersPanel(monitor: monitor, loginItem: loginItem)
                .tint(.runsAccent)
                .environment(\.colorScheme, appearance.resolved)
                .preferredColorScheme(appearance.resolved)
                .task { monitor.start() }
        } label: {
            Image("MenuBarIcon")
                .accessibilityLabel("Runs")
        }
        .menuBarExtraStyle(.window)
    }
}
