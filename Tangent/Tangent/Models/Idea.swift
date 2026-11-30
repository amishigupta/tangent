import Foundation

// These structs mirror the Supabase tables in docs/BUILD_PLAN.md (ideas, memos, insights).
// A struct is a simple bundle of named fields, like a row in a spreadsheet.
// In Phase 2 they hold fake data; from Phase 3 on they'll be filled from Supabase.

/// The five creative modes. Each one shapes the note sections and the draft format.
enum CreativeMode: String, CaseIterable, Identifiable, Codable {
    case songwriter, writer, designer, founder, general

    var id: String { rawValue }

    var label: String { rawValue.capitalized }

    var systemImage: String {
        switch self {
        case .songwriter: "music.note"
        case .writer: "book"
        case .designer: "paintpalette"
        case .founder: "lightbulb"
        case .general: "sparkles"
        }
    }
}

/// One section of an idea's notes, e.g. "Hooks & titles" with a few bullet items.
struct NoteSection: Identifiable, Codable, Hashable {
    var heading: String
    var items: [String]

    var id: String { heading }
}

/// A dashed line on the mind map joining two related ideas on different branches,
/// e.g. "Always left on" and "The light's off", tagged Tension.
/// `from` and `to` must match labels in the idea's map outline exactly.
struct MapLink: Codable, Hashable {
    var from: String
    var to: String
    var type: Insight.Kind
}

/// A row in the `ideas` table.
struct Idea: Identifiable, Hashable {
    var id: UUID
    var userID: UUID?
    var title: String
    var mode: CreativeMode
    var summary: String
    var notes: [NoteSection]
    var mapMarkdown: String
    var mapLinks: [MapLink]
    var draft: String
    var nextPrompts: [String]
    var createdAt: Date
    var updatedAt: Date
}

/// A row in the `memos` table: one recording after it reaches the server.
struct Memo: Identifiable, Hashable {
    enum Status: String, Codable {
        case uploaded, transcribed, routed, rebuilt, failed
    }

    var id: UUID
    var userID: UUID?
    var ideaID: UUID?            // nil until the memo is routed to an idea
    var transcript: String
    var audioPath: String
    var durationSeconds: Double
    var status: Status
    var routeConfidence: Double?
    var routeReason: String?
    var createdAt: Date
}

/// A row in the `insights` table: one thing the thinking partner noticed.
struct Insight: Identifiable, Hashable {
    enum Kind: String, Codable {
        case contradiction, circling, open_question, gap, connection

        /// The friendlier name shown on the card.
        var label: String {
            switch self {
            case .contradiction: "Tension"
            case .circling: "Circling"
            case .open_question: "Unanswered"
            case .gap: "Missing piece"
            case .connection: "Connection"
            }
        }

        var systemImage: String {
            switch self {
            case .contradiction: "arrow.left.arrow.right"
            case .circling: "arrow.triangle.2.circlepath"
            case .open_question: "questionmark.circle"
            case .gap: "puzzlepiece"
            case .connection: "link"
            }
        }
    }

    var id: UUID
    var ideaID: UUID
    var type: Kind
    var text: String
    var memoNumbers: [Int]       // which memos (1, 2, 3...) this insight points to
    var createdAt: Date
}
