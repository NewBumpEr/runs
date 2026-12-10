//
//  RunsTests.swift
//  Tests
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import Darwin
import Foundation
import Testing
@testable import Runs

struct RunsTests {
    @Test func findsAndStopsOwnedTCPListener() async throws {
        let port = try availableTCPPort()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/nc")
        process.arguments = ["-l", "127.0.0.1", String(port)]
        process.standardInput = Pipe()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        defer {
            if process.isRunning { process.terminate() }
            process.waitUntilExit()
        }

        var observed: ListeningProcess?
        for _ in 0..<12 {
            observed = try await LocalServerService.list().first { $0.pid == process.processIdentifier }
            if observed != nil { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        let listener = try #require(observed)
        #expect(listener.ports == [port])
        #expect(listener.canStop)
        #expect(!listener.isSystemServer)
        #expect(listener.metadata.executable?.hasSuffix("/nc") == true)
        #expect(listener.preferredListener?.browserURL?.port == port)
        #expect(try await LocalServerService.details(listener).command?.contains(String(port)) == true)
        try await LocalServerService.stop(listener)
        #expect(try await LocalServerService.list().contains { $0.id == listener.id } == false)
    }

    @Test(arguments: [
        ("ControlCenter", "/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter"),
        ("rapportd", "/usr/libexec/rapportd")
    ])
    func recognizesSystemServersOwnedByTheCurrentUser(name: String, executable: String) {
        let process = ListeningProcess(pid: 100, name: name, owner: getuid(), listeners: [],
                                       identity: nil, metadata: ProcessMetadata(executable: executable))
        let withoutPath = ListeningProcess(pid: 100, name: name, owner: getuid(), listeners: [], identity: nil)

        #expect(process.isSystemServer)
        #expect(withoutPath.isSystemServer)
    }

    @Test func constructsAnIPv6LoopbackURLForWildcardListeners() throws {
        let listener = try #require(Listener(address: "*:8443", family: "IPv6"))
        #expect(listener.browserURL?.absoluteString == "https://[::1]:8443")
    }

    @Test func boundsCommandExecutionTime() {
        #expect(throws: MonitorError.self) {
            try Command.run("/bin/sleep", ["10"], timeout: 0.1)
        }
    }

    @MainActor
    @Test func remembersServerNameAndTagsAfterRestart() throws {
        let suiteName = "RunsTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let address = try #require(Listener(address: "127.0.0.1:3000", family: "IPv4"))
        let metadata = ProcessMetadata(executable: "/usr/local/bin/node", projectDirectory: "/Users/dev/Projects/web")
        let original = ListeningProcess(pid: 100, name: "node", owner: 501, listeners: [address],
                                        identity: nil, metadata: metadata)
        let restarted = ListeningProcess(pid: 200, name: "node", owner: 501, listeners: [address],
                                         identity: nil, metadata: metadata)
        let monitor = ServerMonitor(defaults: defaults)
        #expect(monitor.displayName(for: original) == "web")
        monitor.save(ServerCustomization(name: " Web API ", tagText: " API, local, api "), for: original)
        monitor.refreshInterval = 30

        let reopened = ServerMonitor(defaults: defaults)
        #expect(reopened.displayName(for: restarted) == "Web API")
        #expect(reopened.customization(for: restarted).tags == ["API", "local"])
        #expect(reopened.refreshInterval == 30)
        reopened.save(ServerCustomization(), for: restarted)
        #expect(ServerMonitor(defaults: defaults).displayName(for: restarted) == "web")
    }

    private func availableTCPPort() throws -> Int {
        let descriptor = socket(AF_INET, SOCK_STREAM, 0)
        guard descriptor >= 0 else { throw MonitorError("Couldn’t create a test socket.") }
        defer { close(descriptor) }

        var value = sockaddr_in()
        value.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        value.sin_family = UInt8(AF_INET)
        value.sin_addr.s_addr = inet_addr("127.0.0.1")
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let result = withUnsafeMutablePointer(to: &value) { address in
            address.withMemoryRebound(to: sockaddr.self, capacity: 1) { socketAddress in
                guard bind(descriptor, socketAddress, length) == 0 else { return Int32(-1) }
                return getsockname(descriptor, socketAddress, &length)
            }
        }
        guard result == 0 else { throw MonitorError("Couldn’t allocate a test port.") }
        return Int(UInt16(bigEndian: value.sin_port))
    }
}
