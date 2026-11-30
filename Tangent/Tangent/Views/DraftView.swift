import SwiftUI
import UIKit

/// An idea's draft, shown as formatted Markdown, with a Copy button.
///
/// SwiftUI's Text understands inline Markdown (**bold**, *italic*) but not headings,
/// so we go line by line: "# " and "## " become headings, "- " becomes a bullet,
/// "[Chorus]"-style labels become section labels, and everything else is plain text.
struct DraftView: View {
    let markdown: String

    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Spacer()
                    Button(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc") {
                        UIPasteboard.general.string = markdown   // puts the draft on the clipboard
                        copied = true
                        Task {
                            try? await Task.sleep(for: .seconds(2))
                            copied = false
                        }
                    }
                    .buttonStyle(.bordered)
                    .font(.subheadline)
                }

                ForEach(Array(markdown.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                    lineView(line)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .textSelection(.enabled)
        }
    }

    @ViewBuilder
    private func lineView(_ rawLine: String) -> some View {
        let line = rawLine.trimmingCharacters(in: .whitespaces)
        if line.isEmpty {
            Spacer().frame(height: 6)
        } else if line.hasPrefix("## ") {
            inline(String(line.dropFirst(3))).font(.title3.bold()).padding(.top, 8)
        } else if line.hasPrefix("# ") {
            inline(String(line.dropFirst(2))).font(.title.bold())
        } else if line.hasPrefix("- ") {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("•").foregroundStyle(.secondary)
                inline(String(line.dropFirst(2)))
            }
        } else if line.hasPrefix("[") && line.hasSuffix("]") {
            Text(line).font(.subheadline.bold()).foregroundStyle(.tint).padding(.top, 8)
        } else if line == "( ... )" {
            Text(line).foregroundStyle(.tertiary)   // a gap that still needs writing
        } else {
            inline(line)
        }
    }

    /// Renders **bold** and *italic* inside a line.
    private func inline(_ text: String) -> Text {
        if let attributed = try? AttributedString(markdown: text) {
            return Text(attributed)
        }
        return Text(text)
    }
}

#Preview {
    NavigationStack {
        DraftView(markdown: SampleData.porchLight.draft)
    }
}
