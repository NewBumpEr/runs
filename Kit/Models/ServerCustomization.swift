//
//  ServerCustomization.swift
//  Kit
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import Foundation

struct ServerCustomization: Codable, Equatable {
    var name = ""
    var tags: [String] = []

    init(name: String = "", tagText: String = "") {
        self.name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        var seen = Set<String>()
        tags = tagText.split(separator: ",").compactMap { part in
            let tag = String(part.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
            guard !tag.isEmpty, seen.insert(tag.lowercased()).inserted else { return nil }
            return tag
        }
        tags = Array(tags.prefix(12))
    }
}
