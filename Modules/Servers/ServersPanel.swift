//
//  ServersPanel.swift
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

struct ServersPanel: View {
    let monitor: ServerMonitor
    let loginItem: LoginItem

    @AppStorage("servers.appearance") private var appearance = ServersAppearance.system
    @AppStorage("servers.showProcessIDs") private var showProcessIDs = true
    @AppStorage("servers.showSystemServers") private var showSystemServers = true
    @State private var query = ""
    @State private var expanded: String?
    @State private var processToStop: ListeningProcess?
    @State private var page = Page.servers

    private enum Page {
        case servers
        case settings
        case editor(ListeningProcess)

        var title: String {
            switch self {
            case .servers: "Servers"
            case .settings: "Settings"
            case .editor: "Edit server"
            }
        }

        var showsServers: Bool {
            if case .servers = self { return true }
            return false
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            switch page {
            case .servers:
                serverList
            case .settings:
                ScrollView {
                    ServersSettings(
                        monitor: monitor, loginItem: loginItem, appearance: $appearance,
                        showProcessIDs: $showProcessIDs, showSystemServers: $showSystemServers
                    )
                    .padding(16)
                }
            case .editor(let process):
                ScrollView {
                    ServerEditor(process: process, customization: monitor.customization(for: process)) {
                        monitor.save($0, for: process)
                        page = .servers
                    } dismiss: {
                        page = .servers
                    }
                    .id(process.customizationKey)
                    .padding(16)
                }
            }

            Divider()
            footer
        }
        .frame(width: 428, height: 460)
        .background(Color(nsColor: .windowBackgroundColor))
        .background(WindowAppearance(colorScheme: appearance.resolved))
        .environment(\.colorScheme, appearance.resolved)
        .preferredColorScheme(appearance.resolved)
        .onChange(of: showSystemServers) { _, show in
            if !show, processToStop?.isSystemServer == true { processToStop = nil }
        }
    }

    private var header: some View {
        HStack(spacing: 9) {
            if page.showsServers {
                Button { page = .servers } label: {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .help("Runs")
                .accessibilityLabel("Runs")
            } else {
                IconButton(symbol: "chevron.left", title: "Back to Servers") { page = .servers }
            }

            Text(page.showsServers ? "Runs" : page.title)
                .font(.system(size: 16, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            IconButton(symbol: "gearshape", title: "Server settings") { page = .settings }
                .keyboardShortcut(",", modifiers: .command)
            IconButton(symbol: "power", title: "Quit Runs") { NSApp.terminate(nil) }
                .keyboardShortcut("q", modifiers: .command)
        }
        .frame(minHeight: 30)
        .padding(.horizontal, 15)
        .padding(.vertical, 11)
    }

    private var tabs: some View {
        HStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "server.rack")
                    .font(.system(size: 11, weight: .medium))
                Text("Servers")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(Color.runsInk)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.runsAccent, in: RoundedRectangle(cornerRadius: 7))
            Spacer()
        }
        .padding(.horizontal, 15)
    }

    private var serverList: some View {
        VStack(spacing: 0) {
            tabs.padding(.top, 10)

            searchField
                .padding(.horizontal, 15)
                .padding(.top, 12)

            if let processToStop {
                confirmationPanel(for: processToStop)
                    .padding(.horizontal, 15)
                    .padding(.top, 10)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    if let notice = monitor.notice {
                        NoticeRow(icon: "info.circle", message: notice) { monitor.notice = nil }
                    }
                    ServersView(
                        monitor: monitor, processes: filteredProcesses, showProcessIDs: showProcessIDs,
                        isFiltered: !searchTerm.isEmpty,
                        edit: { page = .editor($0) }, confirmStop: { processToStop = $0 },
                        expanded: $expanded
                    )
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 10)
            }
            .padding(.top, 10)
        }
    }

    private var searchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Search servers, ports, or tags", text: $query)
                .textFieldStyle(.plain)
                .accessibilityIdentifier("server-search")
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .font(.subheadline)
        .padding(.horizontal, 10)
        .frame(height: 31)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(.primary.opacity(0.10)) }
    }

    private var searchTerm: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredProcesses: [ListeningProcess] {
        let visible = showSystemServers ? monitor.processes : monitor.processes.filter { !$0.isSystemServer }
        let term = searchTerm
        guard !term.isEmpty else { return visible }
        return visible.filter { process in
            let fields = [monitor.displayName(for: process), process.automaticName, process.name,
                          String(process.pid)] + monitor.customization(for: process).tags
                + process.ports.map { ":\($0)" }
            return fields.contains { $0.localizedStandardContains(term) }
        }
    }

    private var footer: some View {
        HStack(spacing: 7) {
            if monitor.isRefreshing && monitor.lastUpdated == nil {
                ProgressView().controlSize(.mini)
                Text("Scanning ports…")
            } else if monitor.scanError != nil {
                Label("Scan failed", systemImage: "exclamationmark.circle")
            } else if let date = monitor.lastUpdated {
                let count = filteredProcesses.count
                Circle().fill(Color.green).frame(width: 5, height: 5)
                    .accessibilityHidden(true)
                Text(count == 1 ? "1 server" : "\(count) servers")
                    .monospacedDigit()
                Text("·").accessibilityHidden(true)
                Text(date, style: .time)
                    .monospacedDigit()
                    .accessibilityLabel("Last scan at \(date.formatted(date: .omitted, time: .shortened))")
            }
        }
        .frame(height: 34)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .leading) {
            if page.showsServers {
                Button(action: monitor.refresh) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .medium))
                        .frame(width: 27, height: 27)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Refresh servers")
                .accessibilityLabel("Refresh servers")
                .keyboardShortcut("r", modifiers: .command)
                .disabled(monitor.isRefreshing)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 15)
    }

    private func confirmationPanel(for process: ListeningProcess) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Stop \(monitor.displayName(for: process))?").font(.subheadline.weight(.semibold))
            Text("Runs will send SIGTERM to process \(process.pid).")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("Cancel") { processToStop = nil }
                    .keyboardShortcut(.cancelAction)
                Button("Stop Process", role: .destructive) {
                    processToStop = nil
                    monitor.stop(process)
                }
                .disabled(monitor.scanError != nil || !monitor.processes.contains { $0.id == process.id })
            }
            .controlSize(.small)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct WindowAppearance: NSViewRepresentable {
    let colorScheme: ColorScheme

    func makeNSView(context: Context) -> NSView { configure(NSView()) }

    func updateNSView(_ nsView: NSView, context: Context) { _ = configure(nsView) }

    @discardableResult
    private func configure(_ view: NSView) -> NSView {
        let name: NSAppearance.Name = colorScheme == .dark ? .darkAqua : .aqua
        let appearance = NSAppearance(named: name)
        DispatchQueue.main.async {
            view.window?.appearance = appearance
        }
        return view
    }
}
