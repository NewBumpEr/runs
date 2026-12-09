//
//  Listener.swift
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

struct Listener: Hashable, Sendable {
    let host: String
    let port: Int
    let family: String

    init?(address: String, family: String) {
        guard let separator = address.lastIndex(of: ":"),
              let port = Int(address[address.index(after: separator)...]),
              (1...65535).contains(port) else { return nil }
        self.host = String(address[..<separator]).trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        self.port = port
        self.family = family
    }

    var displayAddress: String {
        host.contains(":") ? "[\(host)]:\(port)" : "\(host):\(port)"
    }

    var browserURL: URL? {
        var components = URLComponents()
        components.scheme = [443, 3443, 4443, 8443, 9443].contains(port) ? "https" : "http"
        components.port = port
        let browserHost = switch host {
        case "*": family == "IPv6" ? "::1" : "127.0.0.1"
        case "0.0.0.0": "127.0.0.1"
        case "::": "::1"
        default: host
        }
        var ipv4 = in_addr()
        var ipv6 = in6_addr()
        if inet_pton(AF_INET, browserHost, &ipv4) == 1 {
            components.host = browserHost
        } else if inet_pton(AF_INET6, browserHost, &ipv6) == 1 {
            components.host = "[\(browserHost)]"
        } else {
            return nil
        }
        return components.url
    }
}
