import SwiftUI

/// An idea's memos in the order they were recorded, numbered 1, 2, 3...
/// (Named MemoTimelineView because SwiftUI already has a built-in view called TimelineView.)
struct MemoTimelineView: View {
    let memos: [Memo]

    var body: some View {
        List {
            ForEach(Array(memos.enumerated()), id: \.element.id) { index, memo in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(.tint, in: Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(memo.createdAt.formatted(date: .abbreviated, time: .shortened))
                            Spacer()
                            Text(memo.durationSeconds.clockString).monospacedDigit()
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        Text(memo.transcript)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.plain)
    }
}

#Preview {
    MemoTimelineView(memos: SampleData.porchLightMemos)
}
