//
//  LocalServerService.swift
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

enum LocalServerService {
    static func list() async throws -> [ListeningProcess] {
        try await Command.background {
            var scanStart = timeval()
            gettimeofday(&scanStart, nil)
            let result = try Command.run("/usr/sbin/lsof", ["-nP", "-iTCP", "-sTCP:LISTEN", "-Fpcuftn"])
            // lsof exits 1 when nothing matches.
            if result.code == 1, result.output.isEmpty,
               result.error.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return [] }
            return parse(try result.checked("Couldn’t read listening TCP sockets")).map { process in
                let identity = ProcessIdentity.read(process.pid).flatMap { identity -> ProcessIdentity? in
                    let started = (identity.startedSeconds, identity.startedMicros)
                    return started <= (UInt64(scanStart.tv_sec), UInt64(scanStart.tv_usec))
                        && identity.owner == process.owner ? identity : nil
                }
                let metadata = identity == nil ? ProcessMetadata() : metadata(for: process.pid)
                let currentIdentity = identity.flatMap { ProcessIdentity.read(process.pid) == $0 ? $0 : nil }
                return ListeningProcess(pid: process.pid, name: process.name, owner: process.owner,
                                        listeners: process.listeners, identity: currentIdentity,
                                        metadata: currentIdentity == nil ? ProcessMetadata() : metadata)
            }
        }
    }

    static func parse(_ output: String) -> [ListeningProcess] {
        var processes: [ListeningProcess] = []
        var pid: pid_t?
        var name = ""
        var owner: uid_t?
        var family = ""
        var listeners = Set<Listener>()

        func appendProcess() {
            guard let pid, !listeners.isEmpty else { return }
            let sorted = listeners.sorted { ($0.port, $0.family, $0.host) < ($1.port, $1.family, $1.host) }
            processes.append(ListeningProcess(pid: pid, name: name.isEmpty ? "Process \(pid)" : name,
                                              owner: owner, listeners: sorted, identity: nil))
        }

        for line in output.split(separator: "\n") {
            let value = String(line.dropFirst())
            switch line.first {
            case "p":
                appendProcess()
                pid = pid_t(value)
                name = ""
                owner = nil
                family = ""
                listeners.removeAll(keepingCapacity: true)
            case "c": name = value
            case "u": owner = uid_t(value)
            case "f": family = ""
            case "t": family = value
            case "n":
                if let listener = Listener(address: value, family: family) { listeners.insert(listener) }
            default: break
            }
        }
        appendProcess()
        return processes.sorted { ($0.ports.first ?? 0, $0.pid) < ($1.ports.first ?? 0, $1.pid) }
    }

    static func details(_ process: ListeningProcess) async throws -> ProcessDetails {
        try await Command.background {
            if let identity = process.identity, ProcessIdentity.read(process.pid) != identity {
                throw MonitorError("This process has already exited.")
            }
            let executable = executablePath(for: process.pid)
            let command = try Command.run("/bin/ps", ["-ww", "-p", String(process.pid), "-o", "command="])
                .checked("Couldn’t read the process command").trimmingCharacters(in: .whitespacesAndNewlines)
            return ProcessDetails(executable: executable, command: command)
        }
    }

    private static func metadata(for pid: pid_t) -> ProcessMetadata {
        guard let executable = executablePath(for: pid) else { return ProcessMetadata() }
        let executableURL = URL(fileURLWithPath: executable)
        if let bundleIndex = executable.range(of: ".app/Contents/", options: .caseInsensitive) {
            let appPath = String(executable[..<bundleIndex.lowerBound]) + ".app"
            let appURL = URL(fileURLWithPath: appPath)
            let bundle = Bundle(url: appURL)
            let appName = bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                ?? bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String
                ?? appURL.deletingPathExtension().lastPathComponent
            return ProcessMetadata(executable: executable, appPath: appPath, appName: appName)
        }

        let runtime = executableURL.lastPathComponent.lowercased()
        let runtimes: Set<String> = ["node", "bun", "deno", "ruby", "php", "java", "uvicorn", "gunicorn"]
        let projectDirectory = runtimes.contains(runtime) || runtime.hasPrefix("python")
            ? workingDirectory(for: pid) : nil
        return ProcessMetadata(executable: executable, projectDirectory: projectDirectory)
    }

    private static func executablePath(for pid: pid_t) -> String? {
        var path = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        let length = proc_pidpath(pid, &path, UInt32(path.count))
        return length > 0 ? String(cString: path) : nil
    }

    private static func workingDirectory(for pid: pid_t) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout.size(ofValue: info))
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let path = withUnsafeBytes(of: &info.pvi_cdir.vip_path) { buffer in
            String(decoding: buffer.prefix { $0 != 0 }, as: UTF8.self)
        }
        guard path.hasPrefix("/"), path != "/", path != FileManager.default.homeDirectoryForCurrentUser.path else {
            return nil
        }
        return path
    }

    static func stop(_ process: ListeningProcess) async throws {
        try await Command.background {
            guard process.canStop, let identity = process.identity,
                  ProcessIdentity.read(process.pid) == identity else {
                throw MonitorError("The process exited or is no longer owned by your account.")
            }
            guard Darwin.kill(process.pid, SIGTERM) == 0 else {
                let message = String(cString: strerror(errno))
                throw MonitorError("Couldn’t stop \(process.name): \(message).")
            }
            for _ in 0..<20 {
                if ProcessIdentity.read(process.pid) != identity { return }
                Thread.sleep(forTimeInterval: 0.1)
            }
            throw MonitorError("\(process.name) is still running after receiving SIGTERM.")
        }
    }
}
