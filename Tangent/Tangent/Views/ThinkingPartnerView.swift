import SwiftUI

/// The sheet that pushes back on an idea: insight cards, then three "Record next" prompts.
struct ThinkingPartnerView: View {
    let insights: [Insight]
    let prompts: [String]
    /// Called with the question when a "Record next" button is tapped.
    let onRecord: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(insights) { insight in
                        InsightCard(insight: insight)
                    }

                    Text("Record next")
                        .font(.title3.bold())
                        .padding(.top, 12)

                    if prompts.isEmpty {
                        Text("You've answered every question here. New ones will appear after Tangent processes your next memo.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    ForEach(prompts, id: \.self) { prompt in
                        Button {
                            onRecord(prompt)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "mic.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(.red)
                                Text(prompt)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding()
                            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("Thinking partner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
}

/// One insight: its type label, the observation and question, and the memos it cites.
private struct InsightCard: View {
    let insight: Insight

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(insight.type.label, systemImage: insight.type.systemImage)
                    .font(.subheadline.bold())
                    .foregroundStyle(.tint)
                Spacer()
                Text(citation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(insight.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }

    /// e.g. "Memo 2" or "Memos 1 & 3"
    private var citation: String {
        let numbers = insight.memoNumbers.map(String.init)
        if numbers.count == 1 { return "Memo \(numbers[0])" }
        return "Memos " + numbers.joined(separator: " & ")
    }
}

#Preview {
    ThinkingPartnerView(
        insights: SampleData.porchLightInsights,
        prompts: SampleData.porchLight.nextPrompts,
        onRecord: { _ in }
    )
}
