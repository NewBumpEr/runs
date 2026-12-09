//
//  Command.swift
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

struct MonitorError: LocalizedError, Sendable {
    let message: String

    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct CommandResult: Sendable {
    let code: Int32
    let output: String
    let error: String

    func checked(_ context: String) throws -> String {
        guard code == 0 else {
            let detail = error.trimmingCharacters(in: .whitespacesAndNewlines)
            throw MonitorError(detail.isEmpty ? "\(context) (exit \(code))." : "\(context): \(detail.prefix(400))")
        }
        return output
    }
}

enum Command {
    static func background<Value: Sendable>(
        _ work: @escaping @Sendable () throws -> Value
    ) async throws -> Value {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result(catching: work))
            }
        }
    }

    static func run(
        _ executable: String,
        _ arguments: [String],
        timeout: Double = 6
    ) throws -> CommandResult {
        let stdout = try captureFile()
        defer { try? stdout.close() }
        let stderr = try captureFile()
        defer { try? stderr.close() }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = stdout
        process.standardError = stderr

        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        try process.run()
        if finished.wait(timeout: .now() + timeout) == .timedOut, process.isRunning {
            process.terminate()
            if finished.wait(timeout: .now() + 0.5) == .timedOut, process.isRunning {
                Darwin.kill(process.processIdentifier, SIGKILL)
            }
            throw MonitorError("\(URL(fileURLWithPath: executable).lastPathComponent) timed out.")
        }

        return CommandResult(
            code: process.terminationStatus,
            output: try read(stdout),
            error: try read(stderr)
        )
    }

    // Anonymous output files avoid pipe backpressure and are reclaimed when closed.
    private static func captureFile() throws -> FileHandle {
        var filename = Array(FileManager.default.temporaryDirectory
            .appendingPathComponent("runs-command.XXXXXX").path.utf8CString)
        let descriptor = mkstemp(&filename)
        guard descriptor >= 0 else { throw MonitorError("Couldn’t create temporary command output.") }
        unlink(filename)
        return FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
    }

    private static func read(_ handle: FileHandle) throws -> String {
        let limit = 16 * 1024 * 1024
        guard try handle.seekToEnd() <= UInt64(limit) else {
            throw MonitorError("Command output exceeded 16 MB.")
        }
        try handle.seek(toOffset: 0)
        return String(decoding: try handle.readToEnd() ?? Data(), as: UTF8.self)
    }
}
