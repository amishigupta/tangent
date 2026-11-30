import Foundation

/// Fake demo data for Phase 2: the Porch Light song (from the PRD demo) and a founder idea.
/// Everything here will be replaced by real data from Supabase in later phases.
enum SampleData {

    // Fixed IDs so the memos and insights can point at their idea.
    static let porchLightID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    static let plannerID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!

    /// Makes a date like Nov 20, 2026 at 9:14 pm.
    private static func date(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        let components = DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)
        return Calendar.current.date(from: components) ?? .now
    }

    // MARK: - Porch Light (songwriter, 3 memos)

    static let porchLight = Idea(
        id: porchLightID,
        title: "Porch Light",
        mode: .songwriter,
        summary: "A breakup song told by the house, which keeps the porch light on for someone who left.",
        notes: [
            NoteSection(heading: "Hooks & titles", items: [
                "Porch Light (working title)",
                "\"I left it on for you\" as the chorus hook",
            ]),
            NoteSection(heading: "Lyric lines", items: [
                "The house keeps the porch light on",
                "She comes back, but the light's off",
            ]),
            NoteSection(heading: "Song sections", items: [
                "Chorus: built around \"I left it on for you\"",
                "Bridge: she returns and the light is off",
                "Verses: not written yet",
            ]),
            NoteSection(heading: "Melody & production", items: [
                "Slow, like a lullaby",
                "Mostly piano with lots of reverb",
            ]),
            NoteSection(heading: "Story & feeling", items: [
                "A breakup seen from the house's point of view",
                "The house waits after the person has gone",
            ]),
        ],
        mapMarkdown: """
        # Porch Light
        ## Concept
        - Breakup song
        - Told by the house
        ## The light
        - Always left on
        - The house waits
        ## Chorus
        - "I left it on for you"
        ## Bridge
        - She comes back
        - The light's off
        ## Sound
        - Slow lullaby feel
        - Piano and reverb
        """,
        mapLinks: [
            MapLink(from: "Always left on", to: "The light's off", type: .contradiction),
            MapLink(from: "\"I left it on for you\"", to: "Always left on", type: .connection),
        ],
        draft: """
        # Porch Light
        *A breakup song, sung by the house.*

        [Verse 1]
        ( ... )
        ( ... )

        [Chorus]
        I left it on for you
        ( ... )

        [Verse 2]
        ( ... )
        ( ... )

        [Bridge]
        She comes back, but the light's off
        ( ... )

        [Chorus]
        I left it on for you
        ( ... )
        """,
        nextPrompts: [
            "Who turned the light off, and when?",
            "What does the house notice the night she leaves?",
            "Sing the chorus hook once, the way you hear it.",
        ],
        createdAt: date(20, 21, 14),
        updatedAt: date(22, 23, 47)
    )

    static let porchLightMemos: [Memo] = [
        Memo(
            id: UUID(), ideaID: porchLightID,
            transcript: "Song idea, a breakup song but from the house's point of view. The house keeps the porch light on.",
            audioPath: "", durationSeconds: 9, status: .rebuilt,
            routeConfidence: 1, routeReason: "First memo, new song idea",
            createdAt: date(20, 21, 14)
        ),
        Memo(
            id: UUID(), ideaID: porchLightID,
            transcript: "For the porch light song, maybe the chorus is just \"I left it on for you.\" Slow, like a lullaby. Mostly piano with lots of reverb.",
            audioPath: "", durationSeconds: 14, status: .rebuilt,
            routeConfidence: 0.93, routeReason: "Mentions the porch light song by name",
            createdAt: date(21, 8, 2)
        ),
        Memo(
            id: UUID(), ideaID: porchLightID,
            transcript: "For the bridge, maybe she does come back, but the light's off.",
            audioPath: "", durationSeconds: 6, status: .rebuilt,
            routeConfidence: 0.88, routeReason: "\"The bridge\" and \"the light\" refer to the song",
            createdAt: date(22, 23, 47)
        ),
    ]

    static let porchLightInsights: [Insight] = [
        Insight(
            id: UUID(), ideaID: porchLightID, type: .contradiction,
            text: "Memo 1 says the house always keeps the light on; memo 3 has the light off when she returns. Is the light going off the twist of the song?",
            memoNumbers: [1, 3], createdAt: date(22, 23, 48)
        ),
        Insight(
            id: UUID(), ideaID: porchLightID, type: .open_question,
            text: "The bridge has her coming back, but nothing yet says why she left or why she returns. What brings her back?",
            memoNumbers: [3], createdAt: date(22, 23, 48)
        ),
        Insight(
            id: UUID(), ideaID: porchLightID, type: .gap,
            text: "You have a chorus hook and a bridge, but no verse lines. What does the house see in the first verse?",
            memoNumbers: [2], createdAt: date(22, 23, 48)
        ),
    ]

    // MARK: - Canvas Study Planner (founder, 2 memos)

    static let planner = Idea(
        id: plannerID,
        title: "Canvas Study Planner",
        mode: .founder,
        summary: "A study planner that pulls assignments from Canvas and splits them into daily chunks.",
        notes: [
            NoteSection(heading: "Problem", items: [
                "Students type due dates in by hand, or don't track them at all",
            ]),
            NoteSection(heading: "Users", items: [
                "Students whose classes use Canvas",
            ]),
            NoteSection(heading: "Solution & features", items: [
                "Syncs assignments and due dates from Canvas",
                "Breaks big assignments into daily chunks",
            ]),
            NoteSection(heading: "Business model", items: [
                "Free for one class",
                "$3 a month for all classes",
            ]),
            NoteSection(heading: "Risks & assumptions", items: [
                "Assumes Canvas lets outside apps read assignments",
                "Assumes students will pay for the sync",
            ]),
            NoteSection(heading: "Experiments to run", items: [
                "Check what Canvas allows outside apps to read",
                "Ask 10 students if they'd pay $3 a month",
            ]),
        ],
        mapMarkdown: """
        # Canvas Study Planner
        ## Problem
        - Due dates typed by hand
        ## Solution
        - Syncs with Canvas
        - Daily assignment chunks
        ## Business model
        - Free for one class
        - $3/month for all
        ## Risks
        - Canvas access unknown
        - Will students pay?
        """,
        mapLinks: [
            MapLink(from: "Syncs with Canvas", to: "Canvas access unknown", type: .gap),
            MapLink(from: "$3/month for all", to: "Will students pay?", type: .open_question),
        ],
        draft: """
        # Canvas Study Planner

        ## Problem
        Students keep track of due dates by hand, or not at all.

        ## Solution
        A planner that pulls assignments straight from Canvas and breaks big ones into daily chunks.

        ## Who it's for
        Students whose classes run on Canvas.

        ## Business model
        Free for one class; **$3 a month** for all classes.

        ## Biggest risk
        It's not yet confirmed that Canvas lets outside apps read assignments.

        ## Next steps
        - Check what Canvas allows outside apps to read
        - Ask 10 students whether they'd pay
        """,
        nextPrompts: [
            "Who did you picture using this first?",
            "What happens if Canvas won't share assignments?",
            "Why would a student pay instead of using a free calendar?",
        ],
        createdAt: date(21, 13, 30),
        updatedAt: date(23, 16, 10)
    )

    static let plannerMemos: [Memo] = [
        Memo(
            id: UUID(), ideaID: plannerID,
            transcript: "App idea: a study planner that pulls your assignments straight from Canvas, so you never type in due dates. Students would pay for this if it synced with Canvas.",
            audioPath: "", durationSeconds: 12, status: .rebuilt,
            routeConfidence: 1, routeReason: "New topic, not related to the song",
            createdAt: date(21, 13, 30)
        ),
        Memo(
            id: UUID(), ideaID: plannerID,
            transcript: "More on the planner: it should break big assignments into daily chunks. Maybe free for one class, three dollars a month for all of them. I need to check if Canvas even lets outside apps read assignments.",
            audioPath: "", durationSeconds: 17, status: .rebuilt,
            routeConfidence: 0.95, routeReason: "Continues the study planner app",
            createdAt: date(23, 16, 10)
        ),
    ]

    static let plannerInsights: [Insight] = [
        Insight(
            id: UUID(), ideaID: plannerID, type: .gap,
            text: "The whole plan rests on reading assignments from Canvas, and memo 2 isn't sure that's allowed. What's the plan if it isn't?",
            memoNumbers: [1, 2], createdAt: date(23, 16, 11)
        ),
        Insight(
            id: UUID(), ideaID: plannerID, type: .open_question,
            text: "Memo 1 says students would pay for the sync; memo 2 charges for more classes. Are they paying for the sync, or for the daily chunks?",
            memoNumbers: [1, 2], createdAt: date(23, 16, 11)
        ),
    ]

    // MARK: - Everything together

    static let ideas: [Idea] = [porchLight, planner]
    static let memos: [Memo] = porchLightMemos + plannerMemos
    static let insights: [Insight] = porchLightInsights + plannerInsights
}
