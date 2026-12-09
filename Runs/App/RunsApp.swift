//
//  RunsApp.swift
//  Runs
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import SwiftUI

@main
struct RunsApp: App {
    @NSApplicationDelegateAdaptor(RunsLaunchDelegate.self) private var launchDelegate
    @State private var monitor = ServerMonitor()

    var body: some Scene {
        RunsMenuBar(monitor: monitor, loginItem: launchDelegate.loginItem)
    }
}
