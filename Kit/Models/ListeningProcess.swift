//
//  ListeningProcess.swift
//  Kit
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import Darwin
import Foundation

struct ProcessIdentity: Equatable, Sendable {
    let owner: uid_t
    let startedSeconds: UInt64
    let startedMicros: UInt64

    static func read(_ pid: pid_t) -> Self? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout.size(ofValue: info))
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        return Self(owner: info.pbi_uid, startedSeconds: info.pbi_start_tvsec, startedMicros: info.pbi_start_tvusec)
    }
}

struct ListeningProcess: Equatable, Identifiable, Sendable {
    let pid: pid_t
    let name: String
    let owner: uid_t?
    let listeners: [Listener]
    let identity: ProcessIdentity?
    let metadata: ProcessMetadata

    var id: String { "\(pid):\(identity?.startedSeconds ?? 0):\(identity?.startedMicros ?? 0)" }
    let ports: [Int]

    init(pid: pid_t, name: String, owner: uid_t?, listeners: [Listener],
         identity: ProcessIdentity?, metadata: ProcessMetadata = ProcessMetadata()) {
        self.pid = pid
        self.name = name
        self.owner = owner
        self.listeners = listeners
        self.identity = identity
        self.metadata = metadata
        ports = Set(listeners.map(\.port)).sorted()
    }

    var automaticName: String { metadata.appName ?? metadata.projectName ?? name }

    var isSystemServer: Bool {
        guard let executable = metadata.executable else {
            return name == "ControlCenter" || name == "rapportd"
        }
        return executable.hasPrefix("/System/") || executable.hasPrefix("/usr/libexec/")
            || executable.hasPrefix("/usr/sbin/")
    }

    var customizationKey: String {
        let source = metadata.appPath ?? metadata.executable ?? name
        let portsKey = ports.map(String.init).joined(separator: ",")
        return [owner.map(String.init) ?? "", source, metadata.projectDirectory ?? "", portsKey]
            .joined(separator: "\u{0}")
    }

    var canStop: Bool { pid > 1 && pid != getpid() && identity?.owner == getuid() }
    var preferredListener: Listener? { listeners.first { $0.browserURL != nil } }
}

struct ProcessMetadata: Equatable, Sendable {
    var executable: String?
    var appPath: String?
    var appName: String?
    var projectDirectory: String?

    var projectName: String? {
        projectDirectory.map { URL(fileURLWithPath: $0).lastPathComponent }
    }
}

struct ProcessDetails: Sendable {
    let executable: String?
    let command: String?
}
