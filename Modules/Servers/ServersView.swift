//
//  ServersView.swift
//  Servers
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import SwiftUI

struct ServersView: View {
    let monitor: ServerMonitor
    let processes: [ListeningProcess]
    let showProcessIDs: Bool
    let isFiltered: Bool
    let edit: (ListeningProcess) -> Void
    let confirmStop: (ListeningProcess) -> Void
    @Binding var expanded: String?

    var body: some View {
        if let error = monitor.scanError {
            NoticeRow(icon: "exclamationmark.circle", message: error)
        }

        if !processes.isEmpty {
            LazyVStack(spacing: 0) {
                ForEach(processes) { process in
                    if process.id != processes.first?.id {
                        Divider().padding(.horizontal, 12)
                    }
                    processRow(process)
                    if expanded == process.id {
                        ProcessDetail(
                            process: process, open: monitor.open,
                            onEdit: { edit(process) }, onStop: { confirmStop(process) },
                            stopping: monitor.stoppingProcesses.contains(process.id),
                            stopDisabled: !process.canStop || monitor.scanError != nil
                        )
                    }
                }
            }
            .background(.background, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.10)) }
        } else if monitor.scanError == nil && monitor.lastUpdated != nil {
            if isFiltered {
                EmptyState(icon: "magnifyingglass", title: "No matching servers",
                           message: "Try a different name, port, or tag.")
            } else if !monitor.processes.isEmpty {
                EmptyState(icon: "server.rack", title: "System servers are hidden",
                           message: "Turn on Show system servers in Settings to see them.")
            } else {
                EmptyState(icon: "server.rack", title: "No TCP listeners",
                           message: "Start a local server to see its listening ports here.")
            }
        }
    }

    private func processRow(_ process: ListeningProcess) -> some View {
        let customization = monitor.customization(for: process)
        let name = monitor.displayName(for: process)
        let subtitle = [name == process.name ? nil : process.name,
                        showProcessIDs ? "PID \(process.pid)" : nil]
            .compactMap { $0 }.joined(separator: " · ")

        return HStack(spacing: 4) {
            Button {
                expanded = expanded == process.id ? nil : process.id
            } label: {
                HStack(spacing: 9) {
                    RowIcon(symbol: process.metadata.appName == nil ? "terminal" : "macwindow")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            .truncationMode(.middle)
                        if !subtitle.isEmpty {
                            Text(subtitle).font(.caption.monospaced()).foregroundStyle(.secondary)
                                .lineLimit(1).truncationMode(.middle)
                        }
                        if !customization.tags.isEmpty {
                            HStack(spacing: 4) {
                                ForEach(customization.tags.prefix(2), id: \.self) { Tag(value: $0) }
                                if customization.tags.count > 2 {
                                    Tag(value: "+\(customization.tags.count - 2)")
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(process.ports.prefix(2), id: \.self) { Tag(value: ":\($0)") }
                    if process.ports.count > 2 { Tag(value: "+\(process.ports.count - 2)") }
                    Image(systemName: expanded == process.id ? "chevron.down" : "chevron.right")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("server-\(process.pid)")
            .accessibilityHint(expanded == process.id ? "Collapse process details" : "Expand process details")
            .contextMenu {
                Button("Edit name & tags") { edit(process) }
                Button("Stop process", role: .destructive) { confirmStop(process) }
                    .disabled(!process.canStop || monitor.scanError != nil || monitor.stoppingProcesses.contains(process.id))
            }

            if let url = process.preferredListener?.browserURL {
                IconButton(symbol: "arrow.up.right", title: "Open \(url.absoluteString) in browser") {
                    monitor.open(url)
                }
            } else {
                Spacer().frame(width: 27)
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 11)
    }
}

private struct ProcessDetail: View {
    let process: ListeningProcess
    let open: (URL) -> Void
    let onEdit: () -> Void
    let onStop: () -> Void
    let stopping: Bool
    let stopDisabled: Bool
    @State private var detail: ProcessDetails?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if let directory = process.metadata.projectDirectory { detailLine("Project folder", directory) }
            if let detail {
                if let path = detail.executable { detailLine("Executable", path) }
                if let command = detail.command, !command.isEmpty { detailLine("Command", command) }
            } else if let error {
                Text(error).font(.caption).foregroundStyle(.secondary)
            } else {
                ProgressView().controlSize(.mini).accessibilityLabel("Loading process details")
            }
            Text("Listening addresses").font(.caption.weight(.semibold))
            ForEach(process.listeners, id: \.self) { listener in
                HStack {
                    Text(listener.displayAddress).font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                    Text(listener.family).font(.caption2).foregroundStyle(.secondary)
                    Spacer()
                    if let url = listener.browserURL {
                        IconButton(symbol: "arrow.up.right", title: "Open \(url.absoluteString) in browser") { open(url) }
                    }
                }
            }
            HStack {
                Button(action: onEdit) { Label("Edit name & tags", systemImage: "tag") }
                Spacer()
                if stopping {
                    ProgressView().controlSize(.small).accessibilityLabel("Stopping process")
                } else {
                    Button("Stop process", role: .destructive, action: onStop)
                        .disabled(stopDisabled)
                }
            }
            .controlSize(.small)
            .padding(.top, 4)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 12)
        .task(id: process.id) {
            detail = nil
            error = nil
            do {
                let reading = try await LocalServerService.details(process)
                if !Task.isCancelled { detail = reading }
            } catch {
                if !Task.isCancelled { self.error = error.localizedDescription }
            }
        }
    }

    private func detailLine(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.semibold))
            Text(value).font(.system(.caption, design: .monospaced)).foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }
}
