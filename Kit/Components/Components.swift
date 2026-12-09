//
//  Components.swift
//  Kit
//
//  Created by Pavlo Mytrovtsiy on 30/11/2026.
//  Using Swift 5 language mode.
//  Running on macOS 14.0 or later.
//
//  Copyright © 2026 Pavlo Mytrovtsiy. All rights reserved.
//

import SwiftUI

extension Color {
    static let runsAccent = Color(red: 74.0 / 255, green: 222.0 / 255, blue: 128.0 / 255)
    static let runsInk = Color(red: 22.0 / 255, green: 31.0 / 255, blue: 27.0 / 255)
}

struct IconButton: View {
    let symbol: String
    let title: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 27, height: 27)
                .background(.primary.opacity(hovering ? 0.08 : 0),
                            in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(title)
        .accessibilityLabel(title)
    }
}

struct NoticeRow: View {
    let icon: String
    let message: String
    var dismiss: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon).foregroundStyle(Color.orange)
                .accessibilityHidden(true)
            Text(message).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let dismiss {
                IconButton(symbol: "xmark", title: "Dismiss message", action: dismiss)
            }
        }
        .font(.caption)
        .padding(10)
        .background(.orange.opacity(0.085), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct EmptyState: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .center, spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 21, weight: .light))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(title).font(.subheadline.weight(.semibold))
            Text(message).font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 16)
        .runsCard()
    }
}

struct RowIcon: View {
    let symbol: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(colorScheme == .dark ? Color.runsAccent : .runsInk)
            .frame(width: 29, height: 29)
            .background(Color.runsAccent.opacity(0.22),
                        in: RoundedRectangle(cornerRadius: 7))
            .accessibilityHidden(true)
    }
}

struct Tag: View {
    let value: String

    var body: some View {
        Text(value)
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .lineLimit(1)
            .padding(.horizontal, 6).padding(.vertical, 3)
            .background(Color.primary.opacity(0.06),
                        in: RoundedRectangle(cornerRadius: 5))
    }
}

struct RowText: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline.weight(.semibold)).lineLimit(1)
            Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    func runsCard() -> some View {
        background {
            RoundedRectangle(cornerRadius: 9)
                .fill(.primary.opacity(0.035))
                .strokeBorder(.primary.opacity(0.09), lineWidth: 1)
        }
    }
}
