# Tangent — Claude Code Build Instructions

Nov 19, 2026 · @Amishi

This is a build plan written for Claude Code. Save it in your project, point Claude Code at it, and it builds Tangent one phase at a time, stopping at each checkpoint until you confirm the work.

## How to use this doc (for Amishi)

You only do four things: save this doc into your project, start Claude Code there, give it the opening message, and reply after each checkpoint.

1. **Export this doc as Markdown** and save it as `docs/BUILD_PLAN.md`. Export the PRD the same way as `docs/PRD.md`. Create the `docs` folder inside your project folder once Phase 0 has made the project; until then, keep the files on your Desktop.
2. **Open Terminal in your project folder and start Claude Code.**
3. **Send this as your first message:**

   ```
   Read docs/BUILD_PLAN.md and docs/PRD.md fully. Follow the Rules for Claude Code section exactly. Start with Phase 0. Before writing anything, tell me your plan for Phase 0 in plain words and wait for me to say go.
   ```

4. **At each checkpoint**, do the tests it lists on your phone, then reply with one of these:
   - `Checkpoint 2 passed` to commit and move on.
   - `Checkpoint 2 failed:` plus what happened, and paste any red Xcode error in full.
5. **If you start a new Claude Code session** (new day, or it lost track), send: `Read docs/BUILD_PLAN.md. We passed Checkpoint N. Start Phase N+1.` The plan file is its memory between sessions.

The phases match your one-week timeline: Phase 0 on Thursday, 1 and 2 over the weekend, 3 on Sunday, 4 on Monday, 5 on Tuesday, 6 on Wednesday, 7 on Thursday.

## Rules for Claude Code

Claude Code: follow these rules for the whole project. They override your defaults.

**Pacing**

1. Work on exactly one phase at a time. Never start a phase until Amishi has written `Checkpoint N passed` for the phase before it.
2. At the start of each phase, explain your plan in plain words: what you'll build, which files you'll create or change, and anything Amishi must do. Wait for her to say go.
3. At the end of each phase, stop. Summarize what changed in under 10 lines, then print that phase's checkpoint tests exactly as written in this doc, and wait.
4. If a checkpoint fails, fix only what failed. Don't refactor or add features while fixing.

**Explaining**

5. Amishi is new to coding. The first time a concept, tool, framework or file type comes up, explain it in one or two plain sentences before using it. Prefer a concrete example over an abstract definition.
6. Anything that must be clicked in Xcode, the Supabase dashboard or iPhone Settings: give numbered, click-by-click steps naming the exact buttons and menus. Don't say "configure X" without saying how.
7. Any Terminal command Amishi must run herself: say what the command does before showing it.

**Safety and reversibility**

8. Never ask Amishi to paste her Anthropic (Claude) API key into chat, and never write it into any file in the project. She sets it herself with the Supabase CLI in Phase 5, in her own Terminal (never with `!` in Claude Code, which would put it in the chat).
9. The Supabase project URL and publishable key may go in a `Config.swift` file; they're designed to live in apps. Never use the Supabase secret or service-role key in the app.
10. Make sure `.gitignore` covers Xcode user files, `.DS_Store`, and the `supabase/.env` and `supabase/functions/.env` files.
11. After Amishi passes a checkpoint, make one git commit named `Phase N: <short summary>` and push it. Before any change that deletes or rewrites existing files, say how to undo it.
12. If an Xcode build fails, ask Amishi to paste the full error text from the Issue Navigator rather than guessing.

**Scope**

13. Build only what this doc describes for the current phase. If you think something else is needed, say so and wait. Never build anything listed under Out of scope.
14. Keep the code simple and readable over clever. Amishi needs to be able to explain how it works when she presents it.

## What we're building

Tangent is a native iPhone app that works like Apple's Voice Memos, with an AI layer: each recording is transcribed, filed into the right ongoing idea, and that idea is rebuilt as a mind map, notes, a draft, and pushback. The full product is in `docs/PRD.md`; this doc is the one-week build.

**In scope this week**

- Record, list, play back and delete memos, including with the screen locked.
- Transcribe each memo on the iPhone with Apple's speech recognition, then upload its audio and transcript to Supabase.
- Route each memo to an existing idea or a new one; ask the user when confidence is below 0.7; let any memo be moved.
- Rebuild an idea after each memo: title, summary, notes, mind-map outline, draft, insights, next prompts.
- Four idea views: Mind map, Notes, Draft, Timeline. A thinking-partner sheet with insight cards and Record next prompts.
- Five creative modes: songwriter, writer, designer, founder, general.
- Anonymous sign-in, so there's no login screen.

**Out of scope this week (don't build)**

- Live Activities, Control Center controls, Action button, Siri and App Intents
- Offline sync; assume a network connection
- Embeddings and pgvector; the routing call receives every idea instead
- Email, Google or Apple sign-in
- App icon, haptics, dark-mode tuning, thumbs on insights, highlighting new map branches
- TestFlight or App Store; the app is installed from Xcode only

## Technical spec

Claude Code: treat this section as the source of truth for names, fields and limits.

**Stack**

| Part | Choice |
|---|---|
| App | Swift, SwiftUI, minimum iOS 18, SwiftData for local memo records |
| Recording | AVFoundation: `AVAudioSession` (record category) and `AVAudioRecorder`, AAC in `.m4a`, mono, 44.1 kHz |
| Background | Background Modes capability with Audio turned on |
| Mind map | A radial "web" (title in the center, branches all around, dashed links between related ideas) drawn with D3 in a `WKWebView` from a bundled local HTML file (`Resources/mindmap.html`); D3 bundled in the app, not loaded from the internet. Opens at a readable zoom centered on the title rather than fitting the screen. (Changed from Markmap in Phase 2 at Amishi's request.) |
| Draft | SwiftUI `Text` with Markdown, or the MarkdownUI package if headings don't render well |
| Backend client | Supabase Swift SDK through Swift Package Manager |
| Backend | Supabase: Postgres, Auth (anonymous sign-in), Storage, Edge Functions in TypeScript |
| Speech to text | Apple's Speech framework (`SFSpeechRecognizer`), on-device when the phone supports it, in `Services/Transcriber.swift`. Free, works offline. (Changed on Dec 1, 2026: OpenAI was dropped for cost, then the Gemini free tier was too overloaded to use.) |
| AI | Anthropic Claude API, model `claude-opus-5-5`, for routing and rebuilding, with structured outputs (`output_config.format`) defined from Zod schemas, called with the official `@anthropic-ai/sdk` from the Edge Functions. API key in the Edge Function secret `ANTHROPIC_API_KEY`; model name in `ANTHROPIC_MODEL`, so it can change without code edits. Paid from Amishi's Console credits (about 3–5 cents per memo); she can set a monthly spend limit in the Console |

**App structure.** Group files into these folders: `Models`, `Views`, `Services` (recorder, player, Supabase client), `Config`, `Resources` (mind map HTML and D3). One SwiftUI view per screen. Keep fake demo data in `Models/SampleData.swift`.

**Screens.** A tab bar with **Recordings** and **Ideas**. Recordings: a list (newest first) with a large red record button at the bottom, timer and level meter while recording. Ideas: a list; tapping opens the idea screen with a segmented control for Mind map, Notes, Draft and Timeline, a mode picker, a button that opens the Thinking partner sheet, and a red record button beside it. Memos recorded on an idea's screen, or answering a Record next question, are filed to that idea directly (no routing). Recordings has a filter (All, Original, Questions, Idea map), and each row shows the question it answered or the idea map it came from. Answered questions disappear from the Thinking partner sheet.

**Data model (Supabase)**

| Table | Columns |
|---|---|
| `ideas` | `id` (uuid), `user_id`, `title`, `mode`, `summary`, `notes` (json), `map_markdown`, `map_links` (json), `draft`, `next_prompts` (json), `created_at`, `updated_at` |
| `memos` | `id`, `user_id`, `idea_id` (nullable until routed), `transcript`, `audio_path`, `duration_seconds`, `status` (uploaded, transcribed, routed, rebuilt, failed), `route_confidence`, `route_reason`, `source` (original, question, idea_map), `prompt` (the Thinking partner question it answers, nullable), `created_at` |
| `insights` | `id`, `idea_id`, `type`, `text`, `memo_numbers` (int array), `created_at` |

Storage bucket `audio`, private, one folder per user id. Row Level Security on for all tables and the bucket: users read and write only their own rows and files. Insights for an idea are deleted and recreated on each rebuild.

**Edge Functions** (JWT verification on; the app calls them as the signed-in user)

| Function | Input | Does | Returns |
|---|---|---|---|
| `transcribe` | `memo_id` | **Not used.** Built for Gemini in Phase 4 and left deployed in case server-side transcription is wanted later; the app transcribes on the phone instead | `transcript` |
| `route-memo` | `memo_id` | Sends the transcript plus every idea's id, title, mode, summary and latest memo to the chat model with the routing schema; saves confidence and reason | the routing result |
| `rebuild-idea` | `idea_id` | Sends the idea's title, mode and every memo numbered in order, plus one-line summaries of the user's other ideas, with the rebuild schema; saves all fields and replaces insights | the updated idea |

The app decides what to do with the routing result: confidence 0.7 or higher files automatically; lower shows the Where does this go? sheet. Filing sets `idea_id` (creating a new idea if needed) and then calls `rebuild-idea`.

**Routing output schema**: `decision` ("existing" or "new"), `idea_id` (string or null), `confidence` (0 to 1), `reason` (under 15 words), `new_title` (up to 5 words), `candidates` (up to 3 objects of idea_id and confidence).

**Routing prompt must say:** people jump between unrelated projects, so match only when clearly the same project; a shared word or mood is not enough; a memo that refers back to something ("for the bridge", "that app") belongs to the idea it refers to.

**Rebuild output schema**: `title` (up to 5 words), `summary` (one sentence), `notes` (list of heading plus items), `map_markdown` (a nested Markdown outline: title as the top heading, 3 to 6 branches, 1 to 5 leaves each, each label up to 6 words), `map_links` (0 to 4 objects of from, to and type, where from and to are exact labels from `map_markdown` on different branches and type is an insight type), `draft` (Markdown), `insights` (1 to 4 objects of type, text, memo_numbers), `next_prompts` (exactly 3 strings).

**Rebuild prompt must say:** use the person's own words; never invent lyrics, characters or features; mark gaps instead; later memos can overrule earlier ones; be a direct collaborator, not a cheerleader, with no praise; insight types are contradiction, circling, open_question, gap, connection; each insight is one specific observation plus one question and cites memo numbers; next prompts must be new questions, never repeating one a memo has already answered (memos carry the `prompt` they answered).

**Creative modes**

| Mode | Note sections | Draft format |
|---|---|---|
| songwriter | Hooks & titles, Lyric lines, Song sections, Melody & production, Story & feeling | Lyric sheet with [Verse], [Chorus], [Bridge] labels; missing lines shown as ( ... ) |
| writer | Premise, Characters, Scenes & beats, Themes, World & setting | Logline, then numbered scenes or beats, then open threads |
| designer | Core concept, Users & context, Visual & interaction ideas, References, Constraints | One-page design brief |
| founder | Problem, Users, Solution & features, Business model, Risks & assumptions, Experiments to run | One-page pitch memo |
| general | Core idea, Key points, Examples, Questions | Clear write-up with headings |

## Everything you need to provide, and when

Claude Code can write the code, but these things only you can do. Have each ready by the phase listed.

| By phase | What you provide | Where you get it |
|---|---|---|
| 0 | A Mac with Xcode installed and opened once | Mac App Store |
| 0 | Your Apple ID added to Xcode | Xcode, Settings, Accounts |
| 0 | Your iPhone, a cable, and Developer Mode turned on | iPhone Settings, Privacy & Security (appears after first connecting to Xcode) |
| 0 | An empty GitHub repository's URL | github.com, New repository |
| 0 | Homebrew and the Supabase CLI installed | brew.sh, then the Supabase install instructions |
| 1 | Permission to use the microphone when the app asks | Tap Allow on your phone |
| 2 | Your reaction to how the screens look | Your eyes |
| 3 | A Supabase project, its **Project URL** and **publishable key** | Supabase dashboard, Project Settings, API |
| 3 | Anonymous sign-ins turned on | Supabase dashboard, Authentication, Sign In / Providers |
| 4 | Logging in to the Supabase CLI and linking the project | Terminal; it opens your browser |
| 4 | Allowing speech recognition when the app asks | Tap Allow on your phone |
| 5 | **Your Anthropic API key, typed by you** into the secrets command, and Console credits (with an optional monthly spend limit) | platform.claude.com, Settings, API keys and Billing |
| 5 to 7 | The three demo memos and 20 test memos, spoken by you | The PRD demo script |

Paste the Supabase URL and publishable key into Claude Code when it asks; those are safe to share. Never paste your Anthropic key into chat.

## Phase 0: Setup and run on the phone (Thursday)

**Goal:** an empty Tangent app runs on Amishi's iPhone, and the project is on GitHub.

**Claude Code does**

1. Check that Xcode, Git, Homebrew and the Supabase CLI are installed, and explain any that are missing.
2. Walk Amishi through creating the Xcode project click by click: iOS App, name Tangent, interface SwiftUI, storage SwiftData, minimum iOS 18, saved in a folder she chooses.
3. Create the `docs` folder and remind her to move `BUILD_PLAN.md` and `PRD.md` into it.
4. Add the `.gitignore`, connect the GitHub repository, and make the first commit.
5. Walk her through choosing her Personal Team under Signing & Capabilities and running on her iPhone, including trusting the developer profile on the phone.

**You provide:** your Apple ID in Xcode, your iPhone and cable, Developer Mode on, the GitHub repository URL.

> **Checkpoint 0**
>
> - [ ] Tangent opens on your iPhone and shows a starter screen.
> - [ ] Your GitHub repository shows the project files.
> - [ ] `docs/BUILD_PLAN.md` and `docs/PRD.md` are in the project.

## Phase 1: Record and play back (Saturday)

**Goal:** a Voice Memos-style recorder that works with the screen locked, with no network.

**Claude Code does**

1. Add the microphone permission message, with click-by-click steps if it must be set in Xcode's Info tab.
2. Walk Amishi through adding the Background Modes capability with Audio checked.
3. Build a recorder service with start, stop, elapsed time and audio level, and a player service.
4. Save each recording as a SwiftData record: id, file name, date, duration, and an `uploadStatus` set to "local".
5. Build the Recordings tab: list newest first with date and duration, tap to play, swipe to delete (deleting the file too), and a large red record button with a timer and level meter.
6. Handle a denied permission (show a message pointing to Settings), a phone call interruption (stop and save), and recordings under one second (discard).

**You provide:** tap Allow when the app asks for the microphone.

> **Checkpoint 1**
>
> - [ ] Record 10 seconds; it appears at the top of the list with the right duration.
> - [ ] Tap it; you hear yourself.
> - [ ] Start recording, lock the phone, talk for 1 minute, unlock and stop. The recording is about 1 minute long and plays fully.
> - [ ] Swipe to delete a recording; it disappears and stays gone after reopening the app.
> - [ ] Everything above also works in airplane mode.

## Phase 2: Idea screens with fake data (Saturday and Sunday)

**Goal:** every idea screen exists and looks right, using the Porch Light example, with no AI yet.

**Claude Code does**

1. Create Swift models matching the data model, and `SampleData.swift` with the Porch Light idea (songwriter, 3 memos) and the Canvas Study Planner idea (founder, 2 memos) from the PRD demo.
2. Add the Ideas tab: title, mode and memo count per idea.
3. Build the idea screen with the segmented control and the mode picker.
4. **Mind map:** bundle D3 in `Resources`, load a local HTML page in a `WKWebView`, and pass it the idea's `map_markdown` and `map_links`. Draw a radial web with the title in the center and dashed, labeled links between related ideas. Pinch to zoom must work.
5. **Notes:** one card per section with bullet items. **Draft:** formatted Markdown with a Copy button. **Timeline:** numbered memos with date and transcript.
6. **Thinking partner** sheet: insight cards labeled by type (Tension, Circling, Unanswered, Missing piece, Connection) with the memo numbers they cite, and three Record next buttons that switch to the Recordings tab and start recording with the question shown above the button.

**You provide:** your opinion on the look. Say what to change before passing.

> **Checkpoint 2**
>
> - [ ] The Ideas tab lists Porch Light and Canvas Study Planner.
> - [ ] Porch Light's mind map shows the title in the middle with branches, and you can zoom it.
> - [ ] Notes, Draft and Timeline each show the Porch Light content; Copy puts the draft on your clipboard.
> - [ ] The thinking-partner sheet shows the Tension card citing memos 1 and 3.
> - [ ] Tapping a Record next prompt starts a recording with the question visible.
> - [ ] You'd be happy showing these screens to someone.

## Phase 3: Supabase and uploads (Sunday)

**Goal:** every new recording uploads to Supabase and gets a memo row, with the app signed in automatically.

**Claude Code does**

1. Explain what Supabase is and what Row Level Security does, in plain words.
2. Write a SQL setup file in `supabase/migrations` that creates the three tables, the private `audio` bucket, and Row Level Security policies so each user sees only their own rows and files.
3. Give click-by-click steps to run that SQL in the Supabase dashboard's SQL Editor, and to turn on anonymous sign-ins.
4. Walk Amishi through adding the Supabase Swift package in Xcode (File, Add Package Dependencies).
5. Create `Config.swift` with the Project URL and publishable key she pastes in, and a Supabase client that signs in anonymously on first launch and reuses the session after.
6. After each recording: upload the audio to `audio/<user id>/<memo id>.m4a`, insert a `memos` row with status `uploaded`, and update the local record's `uploadStatus`. Show a small status label under each recording.

**You provide:** a Supabase project, its Project URL and publishable key (paste them when asked), anonymous sign-ins switched on, and running the SQL file in the dashboard.

> **Checkpoint 3**
>
> - [ ] Record a memo. Its status label goes from Uploading to Uploaded.
> - [ ] In the Supabase dashboard, Table Editor, `memos` has a new row with your `audio_path`.
> - [ ] Storage, `audio` bucket, has the file, and it plays when you download it.
> - [ ] Authentication, Users, shows one anonymous user.
> - [ ] Close and reopen the app; it's still the same user (no second anonymous user appears).

## Phase 4: Transcription (Monday)

**Goal:** a few seconds after recording, the transcript appears under the memo.

**Claude Code does**

1. Explain what speech recognition on the iPhone is and why it's used (free, offline, private).
2. Add `Services/Transcriber.swift` using Apple's Speech framework, on-device when supported, and the speech recognition permission text.
3. After each recording: transcribe on the phone, then upload the audio and insert the `memos` row with the transcript and status `transcribed`. Show statuses Transcribing, Uploading, Saved, or Failed with a Retry button; show the transcript under the memo as soon as the phone has it.
4. (Done earlier in this phase and still needed later: Supabase CLI login. Done earlier and now unused: the `transcribe` Edge Function and its Gemini secrets.)

**You provide:** tapping Allow when the app asks for speech recognition.

> **Checkpoint 4**
>
> - [ ] Record "Testing one two three, this is Tangent." The transcript appears under it within about 10 seconds, with those words.
> - [ ] The `memos` row now has the transcript and status `transcribed`.
> - [ ] Search the project folder for "sk-ant-" and for the first 8 characters of your Gemini key: nothing is found. No key is in the code.
> - [ ] Turn on airplane mode, record, then turn it off and tap Retry; it transcribes.

## Phase 5: Route each memo to an idea (Tuesday)

**Goal:** each transcribed memo is filed into the right idea automatically, or Tangent asks.

**Claude Code does**

1. Walk Amishi through creating an Anthropic API key in the Claude Console and checking her credits, then give her the command to store `ANTHROPIC_API_KEY` (from her clipboard with `$(pbpaste)`) and `ANTHROPIC_MODEL` set to `claude-opus-5-5`, to run in her own Terminal. Don't run it for her.
2. Write and deploy `route-memo` with the routing schema and prompt rules from the Technical spec. If the user has no ideas yet, skip the model call and return `new` with confidence 1.
3. In the app, call it after transcription. At 0.7 or higher, file automatically: set `idea_id` (creating the idea with `new_title` if needed), then show a banner "Filed to <title>" with a **Wrong idea?** button.
4. Below 0.7, show a **Where does this go?** sheet: the memo's transcript, the top guesses with match percentages, Start a new idea, and Discard.
5. Add **Move to** on each memo in an idea's Timeline. Moving reassigns the memo; if the old idea has no memos left, delete it.
6. Replace the fake ideas with real ideas from Supabase in the Ideas tab. Keep `SampleData.swift` for previews only.
7. For now, a new idea's mind map, notes and draft can be empty. Rebuilding comes next.

**You provide:** an Anthropic API key from the Claude Console, typed into the secrets command yourself, and the three demo memos, spoken in order, from the PRD demo script.

> **Checkpoint 5**
>
> - [ ] Memo 1 ("a breakup song from the house's point of view...") creates a new idea.
> - [ ] Memo 2 (an unrelated app idea) creates a second idea instead of joining the song.
> - [ ] Memo 3 ("for the bridge, maybe she does come back, but the light's off") files into the song idea automatically, with a sensible reason in the banner.
> - [ ] A vague memo ("something about color, maybe") opens the Where does this go? sheet.
> - [ ] Wrong idea? and Move to both move a memo, and the Ideas tab updates.

**Fallback if routing isn't reliable by Tuesday night:** tell Claude Code to always show the sheet with the top guess preselected. The demo still shows the AI choosing.

## Phase 6: Rebuild, thinking partner and modes (Wednesday)

**Goal:** each memo grows its idea's map, notes and draft, and the thinking partner pushes back.

**Claude Code does**

1. Write and deploy `rebuild-idea` with the rebuild schema and prompt rules, using the idea's mode to pick note sections and draft format.
2. In the app, call it after every filing and every Move to (for both ideas). Show the status Rebuilding, then refresh the idea screen.
3. Feed real `map_markdown`, `map_links`, notes, draft, insights and next prompts into the Phase 2 screens.
4. Make the mode picker save the idea's mode and trigger a rebuild. Default new ideas to songwriter, with a setting to change the default.

**You provide:** your judgment on whether the insights are sharp or generic. If they're generic, say so; Claude Code should tighten the prompt.

> **Checkpoint 6**
>
> - [ ] After the three demo memos, the song idea's mind map has branches for the hook, the story, and the bridge.
> - [ ] The Draft tab shows a lyric sheet with [Chorus] and [Bridge] labels and ( ... ) for missing lines.
> - [ ] The thinking partner flags the tension between the light always on (memo 1) and the light off (memo 3).
> - [ ] Switching the app idea to founder mode rebuilds its notes with Problem, Users and similar sections.
> - [ ] No insight praises the idea.

## Phase 7: Test and rehearse (Thursday)

**Goal:** confidence that the demo works, and a fresh install.

**Claude Code does**

1. Write `docs/TEST_MEMOS.md`: 20 short memo scripts across 4 made-up ideas, including 3 deliberately ambiguous ones, each with the idea it should land in.
2. After Amishi records them, help her read the `memos` table to count correct filings, and fix the single worst problem.
3. Remind her to reinstall from Xcode so the 7-day free build is fresh, and make the final commit.

**You provide:** recording the 20 test memos, and three rehearsals of the demo script.

> **Checkpoint 7**
>
> - [ ] At least 17 of 20 test memos land where you expected.
> - [ ] Three full demo rehearsals in a row with no crash.
> - [ ] The app was reinstalled from Xcode today.
> - [ ] Everything is committed and pushed to GitHub.

## Troubleshooting

If one of these shows up, paste the error into Claude Code along with the matching line below.

| What you see | Likely cause | What to ask Claude Code |
|---|---|---|
| App crashes the moment you tap Record | Microphone permission message missing | "Add the microphone usage description and walk me through it in Xcode." |
| "Signing requires a development team" or "Untrusted Developer" | Personal Team not selected, or not trusted on the phone | "Walk me through signing with my Personal Team and trusting it on my iPhone." |
| App won't open after a week | Free builds expire after 7 days | Plug in and run from Xcode again; no code change needed |
| Recording stops when the screen locks | Background Modes: Audio not on, or wrong audio session setup | "Check Background Modes and the audio session category." |
| Upload fails with a permission or "row-level security" error | A Row Level Security policy blocks the request | "Show me the policies for this table and fix the one that blocks it." |
| Edge Function returns 401 | The app isn't sending the signed-in user's token | "Check that we invoke the function through the Supabase client while signed in." |
| Edge Function returns 500 | Usually a missing secret or a Claude API error | "Show me the function logs from the dashboard and explain the error." |
| Claude error about the model name | The model name changed or was retired | Update the `ANTHROPIC_MODEL` secret; no redeploy of the app |
| Claude error 429 or 529 | Rate limit or Claude temporarily overloaded | The SDK retries automatically; if it persists, wait a minute and tap Retry |
| Transcript is empty or wrong language | The phone's language setting, or no speech heard | Check Settings, General, Language & Region; speak closer to the mic |
| Supabase requests suddenly all fail | Free projects pause after a week with no activity | Open the Supabase dashboard and restore the project |
| Mind map is blank | The web view can't find the bundled D3 file | "Check d3.js and mindmap.html are in the app bundle and the HTML path is right." |
