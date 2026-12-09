//
//  ServerMonitor.swift
//  Kit
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import AppKit
import Observation

@MainActor @Observable
final class ServerMonitor {
    private(set) var processes: [ListeningProcess] = []
    private(set) var isRefreshing = false
    private(set) var scanError: String?
    private(set) var lastUpdated: Date?
    private(set) var stoppingProcesses = Set<String>()
    var notice: String?
    private(set) var customizations: [String: ServerCustomization]
    var refreshInterval: Int {
        didSet {
            defaults.set(refreshInterval, forKey: "servers.refreshInterval")
            if polling != nil {
                polling?.cancel()
                polling = nil
                start()
            }
        }
    }

    static let refreshIntervals = [3, 5, 10, 30, 60]
    @ObservationIgnored private let defaults: UserDefaults

    @ObservationIgnored private var polling: Task<Void, Never>?
    @ObservationIgnored private var needsRescan = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedInterval = defaults.integer(forKey: "servers.refreshInterval")
        refreshInterval = Self.refreshIntervals.contains(savedInterval) ? savedInterval : 5
        customizations = defaults.data(forKey: "servers.customizations")
            .flatMap { try? JSONDecoder().decode([String: ServerCustomization].self, from: $0) } ?? [:]
    }

    func customization(for process: ListeningProcess) -> ServerCustomization {
        customizations[process.customizationKey] ?? ServerCustomization()
    }

    func displayName(for process: ListeningProcess) -> String {
        let name = customization(for: process).name
        return name.isEmpty ? process.automaticName : name
    }

    func save(_ customization: ServerCustomization, for process: ListeningProcess) {
        customizations[process.customizationKey] = customization == ServerCustomization() ? nil : customization
        if let data = try? JSONEncoder().encode(customizations) {
            defaults.set(data, forKey: "servers.customizations")
        }
    }

    deinit { polling?.cancel() }

    func start() {
        guard polling == nil else { return }
        refresh()
        polling = Task { [weak self] in
            while !Task.isCancelled {
                guard let interval = self?.refreshInterval else { return }
                do { try await Task.sleep(for: .seconds(interval)) }
                catch { return }
                guard let self else { return }
                self.refresh()
            }
        }
    }

    func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true
        Task {
            repeat {
                needsRescan = false
                do {
                    let reading = try await LocalServerService.list()
                    if processes != reading { processes = reading }
                    scanError = nil
                    lastUpdated = .now
                } catch {
                    scanError = error.localizedDescription
                }
            } while needsRescan
            isRefreshing = false
        }
    }

    func stop(_ process: ListeningProcess) {
        guard scanError == nil, process.canStop,
              processes.contains(where: { $0.id == process.id }),
              stoppingProcesses.insert(process.id).inserted else { return }

        Task {
            do { try await LocalServerService.stop(process) }
            catch { notice = error.localizedDescription }
            stoppingProcesses.remove(process.id)

            if isRefreshing {
                // The scan already in progress may predate the stop.
                needsRescan = true
            } else {
                refresh()
            }
        }
    }

    func open(_ url: URL) {
        if !NSWorkspace.shared.open(url) { notice = "Couldn’t open \(url.absoluteString)." }
    }
}
