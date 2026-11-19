# Tangent — PRD

Nov 18, 2026 · @Amishi

## Overview

Tangent is a voice-first iPhone app and thinking partner for creatives: you ramble an idea whenever it hits, and Tangent files it into the right evolving project, redraws that project's mind map, and pushes back on your thinking.

The problem is not capturing ideas. Phones already do that. The problem is that creative ideas arrive in fragments across days, and the fragments never meet. A songwriter's hook from Monday and a verse from Thursday sit in separate voice memos, untitled, until they are forgotten.

Existing AI voice-note apps transcribe and summarize each memo well, but treat each one as a standalone note. Tangent treats each memo as one piece of a larger thought, and its job is to put the pieces together.

## Target users

Tangent is for people whose work starts as half-formed ideas spoken out loud. Each user picks a creative mode, which changes how Tangent structures their ideas.

| Mode | Typical fragment | What Tangent pulls out |
|---|---|---|
| Songwriter | "Hook idea: something about leaving the porch light on" | Hooks, lyric lines, melody and production notes, song sections |
| Writer / screenwriter | "What if the sister already knew?" | Characters, scenes, plot beats, themes |
| Designer | "The onboarding should feel like opening a gift" | Concepts, references, constraints, open design questions |
| Founder | "Students would pay for this if it synced with Canvas" | Problem, users, features, risks, experiments to run |
| General | Anything | Themes, key points, questions, next steps |

The primary persona for the demo is a songwriter: fragments are short, arrive at random times, and only make sense once combined.

## Competitive landscape and differentiation

AI voice notes is a crowded category, so Tangent competes on what happens after transcription, not on transcription itself.

| App | What it does well | Where it stops |
|---|---|---|
| Voicenotes | Transcription, summaries, ask-your-notes chat, related notes | Memos stay separate; linking is loose |
| Cleft | Formatting memos into outlines and drafts; "rolling notes" | You choose which note to add to |
| AudioPen | Turning rambles into clean prose | One memo, one output |
| EchoWeave | Voice to mind map | Map per session, no pushback |

Tangent's three differentiators:

1. **Automatic filing with honest uncertainty.** Each memo is routed to the right idea, or starts a new one. When confidence is low, Tangent asks instead of guessing.
2. **A thinking partner that pushes back.** It flags contradictions between memos, ideas you keep circling without deciding, and questions you never answered.
3. **Creative modes.** Structure matches the craft: a song is hooks and sections, a screenplay is characters and beats.

## Core features

The prototype ships five features, in priority order.

1. **Capture.** One-tap recording in a native iPhone app that feels like Apple's Voice Memos, and keeps recording with the screen locked.
2. **Auto-filing across sessions.** Every memo is compared with all existing ideas. Tangent either appends it to one, starts a new idea, or, when confidence is below 70%, shows a "Where does this go?" prompt with its top guesses.
3. **Living idea views.** Each idea is rebuilt after every memo and can be viewed four ways:
   - Mind map: the idea as a branching map, redrawn as it grows
   - Notes: structured sections in the mode's vocabulary
   - Draft: the fragments stitched into one readable piece (a lyric sheet, a scene outline, a one-pager)
   - Timeline: every memo, in order, with its transcript and audio
4. **Thinking partner.** A panel per idea with contradictions, circling, unanswered questions, and two or three prompts to record next. A cross-idea check notes when two separate ideas look connected.
5. **Creative modes.** Five modes (songwriter, writer, designer, founder, general) set the sections, vocabulary and draft format.

Out of scope for the one-week prototype: Control Center and Action button capture, a Lock Screen recording timer, offline sync, real sign-in (it signs in anonymously), sharing, and App Store release.

## How it works

Each memo is routed to an idea, or Tangent asks you:

```
Record a memo  →  Transcribe  →  Route to an idea  →  Confident?
(on your iPhone)  (gpt-transcribe)  (match or new idea)     │
                                                   yes ─────┤───── no
                                                    ↓              ↓
                       Idea views  ←  Update the idea  ←  Ask where it goes
                   (4 switchable formats) (notes, map, pushback)  (top 3 guesses; you choose)
```

Each memo makes three OpenAI calls: one transcription and two reasoning calls.

1. **Transcribe** with `gpt-transcribe`, OpenAI's recommended model for new file transcription.
2. **Route** with `gpt-5.4-mini`. The model sees the new transcript plus a one-line summary of every existing idea and returns JSON: the matching idea or "new", a confidence score, and a reason.
3. **Update** with `gpt-5.4-mini`. The model receives the idea's current state and all of its memos, and returns the rebuilt notes, mind-map tree, draft, and insights as JSON.

The prototype is a native iPhone app (Swift and SwiftUI) installed from Xcode. Memos, audio and ideas are stored in Supabase, and all three calls run in Supabase Edge Functions, so the OpenAI key never ships inside the app. Model names are stored as Edge Function settings and can change without touching the app.

## Demo script for OpenAI (about 3 minutes)

The demo shows three fragments arriving separately and Tangent assembling them, then pushing back. Set the mode to Songwriter and start from an empty workspace.

1. **The problem (20 s).** "Creatives don't lack ideas. They lack a way to make fragments from different days meet."
2. **Memo 1 (30 s).** Record: "Song idea, a breakup song but from the house's point of view. The house keeps the porch light on." A new idea appears with a hook and a two-branch mind map.
3. **Memo 2, a different topic (20 s).** Record a short design thought for an app. Tangent starts a second idea instead of polluting the song.
4. **Memo 3, back to the song (40 s).** Record: "For the bridge, maybe she does come back, but the light's off." Tangent files it under the song without being told, and the mind map grows a Bridge branch.
5. **Pushback (30 s).** Open Thinking partner. It flags the tension between "the light is always on" and "the light's off", and asks whether that is the twist.
6. **Formats (20 s).** Switch to Draft: a lyric-sheet outline. Switch to Timeline: all three memos with audio.
7. **Close (20 s).** "Every voice-notes app transcribes. Tangent connects."

Setup: mirror the iPhone to the screen with a cable so the audience sees every step. Backup: a second account with the Porch Light workspace already built, in case the mic or network fails.

## Success metrics

The prototype succeeds if filing is right and the pushback is worth reading. Targets are proposed, to be checked with 5 to 10 test users.

| Metric | How it is measured | Target |
|---|---|---|
| Filing accuracy | Memos filed to the idea the user would have chosen | 85% or higher |
| Clarify rate | Memos that trigger "Where does this go?" | 10 to 20% (asks when unsure, not constantly) |
| Useful pushback | Insight cards a user marks helpful | 1 or more per idea per week |
| Return capture | Users who record a second memo into an existing idea within 7 days | 50% or higher |
| Time to structure | Seconds from end of recording to updated map | Under 10 s |

## Risks, open questions, and roadmap

The biggest risk is wrong filing: one misfiled memo erodes trust faster than ten correct ones build it.

**Risks and mitigations**

- Misfiling → confidence threshold, "Where does this go?" prompt, and a one-click Move on every memo
- Generic pushback → insights must quote the specific memos they come from
- Privacy of personal voice notes → each user's memos and audio are protected by Supabase row-level security, and the OpenAI key stays in Edge Functions, never in the app
- Cost at scale → short memos and a mini model keep each memo to a few cents (to be measured)
- Free iPhone builds stop opening after 7 days → reinstall from Xcode the day before the demo

**Open questions**

- Should Tangent ever merge two existing ideas on its own, or only suggest it?
- How much of a user's history should each memo be compared against once there are hundreds of ideas?

**Roadmap**

1. Now: iPhone prototype installed from Xcode (this demo)
2. Next: Control Center and Action button capture, a Lock Screen recording timer, offline sync, similarity search so routing scales past about 30 ideas, and TestFlight
3. Later: real-time thinking out loud with live map updates, using OpenAI's realtime transcription
