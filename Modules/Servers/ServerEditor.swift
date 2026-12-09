//
//  ServerEditor.swift
//  Servers
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import SwiftUI

struct ServerEditor: View {
    let process: ListeningProcess
    let save: (ServerCustomization) -> Void
    let dismiss: () -> Void
    @State private var name: String
    @State private var tags: String

    init(process: ListeningProcess, customization: ServerCustomization,
         save: @escaping (ServerCustomization) -> Void, dismiss: @escaping () -> Void) {
        self.process = process
        self.save = save
        self.dismiss = dismiss
        _name = State(initialValue: customization.name)
        _tags = State(initialValue: customization.tags.joined(separator: ", "))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 9) {
                RowIcon(symbol: "terminal")
                RowText(title: process.automaticName,
                        subtitle: process.ports.map { ":\($0)" }.joined(separator: "   "))
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Display name").font(.subheadline.weight(.medium))
                TextField("Display name", text: $name, prompt: Text(process.automaticName))
                    .labelsHidden()
                    .accessibilityIdentifier("server-name")
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("Tags").font(.subheadline.weight(.medium))
                TextField("Tags", text: $tags, prompt: Text("frontend, local"))
                    .labelsHidden()
                    .accessibilityIdentifier("server-tags")
                Text("Separate tags with commas.").font(.caption).foregroundStyle(.secondary)
            }

            HStack {
                Button("Reset") {
                    name = ""
                    tags = ""
                }
                .disabled(name.isEmpty && tags.isEmpty)
                Spacer()
                Button("Cancel", action: dismiss).keyboardShortcut(.cancelAction)
                Button("Save") { save(ServerCustomization(name: name, tagText: tags)) }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(14)
        .runsCard()
    }
}
