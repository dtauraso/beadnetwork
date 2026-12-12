import SwiftUI

struct PoleCard<Content: View>: View {
    var title = ""
    var note = ""
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                HStack {
                    Text(title)
                    Spacer()
                    Text(note)
                }
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .textCase(.uppercase)
                .foregroundStyle(PoleColors.muted)
            }
            content
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PoleColors.panel, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(PoleColors.line))
    }
}

struct PoleMeter: View {
    var fraction: Double
    var color: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(PoleColors.line)
                Capsule().fill(color).frame(width: geo.size.width * Pole.clamp(fraction, 0, 1))
            }
        }
        .frame(height: 8)
    }
}

struct PoleStatus: View {
    var ok: Bool
    var text: String

    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(ok ? PoleColors.ok : PoleColors.danger).frame(width: 9, height: 9)
            Text(text).font(.system(size: 13, weight: .medium))
        }
        .foregroundStyle(ok ? PoleColors.ok : PoleColors.danger)
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background((ok ? PoleColors.ok : PoleColors.danger).opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct PoleRow: View {
    var key: String
    var hint: String
    var value: String
    var color = PoleColors.ink

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("\(Text(key).foregroundColor(PoleColors.ink))  \(Text(hint).font(.system(size: 11)).foregroundColor(PoleColors.muted))")
            Spacer()
            Text(value).font(.system(size: 13, weight: .semibold, design: .monospaced)).foregroundStyle(color)
        }
        .font(.system(size: 13))
    }
}

struct PoleSwatch: View {
    var color: Color
    var text: String
    var dashed = false

    var body: some View {
        HStack(spacing: 6) {
            if dashed {
                Rectangle().stroke(color, style: StrokeStyle(lineWidth: 2, dash: [3, 3])).frame(width: 14, height: 1)
            } else {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 12, height: 12)
            }
            Text(text).font(.system(size: 12)).foregroundStyle(PoleColors.muted)
        }
    }
}

struct PoleTabButton: View {
    var title: String
    var color: Color
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(title).font(.system(size: 13, weight: .semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(selected ? PoleColors.ink : PoleColors.muted)
            .background(selected ? PoleColors.panel : .clear, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? color : PoleColors.line))
        }
        .buttonStyle(.plain)
    }
}
