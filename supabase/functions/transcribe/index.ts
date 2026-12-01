// transcribe: turns a memo's audio into text.
//
// Input:   { "memo_id": "<uuid>" }
// Does:    downloads the memo's audio from storage, sends it to Gemini,
//          saves the transcript on the memo and sets its status to "transcribed".
// Returns: { "transcript": "..." }
//
// auth: "user" means only signed-in users can call this. The `supabase` client below acts
// as that user, so Row Level Security applies: nobody can transcribe someone else's memo.

import "@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "@supabase/server";
import { encodeBase64 } from "@std/encoding/base64";
import { generate, GeminiError, secret } from "../_shared/gemini.ts";

const PROMPT =
  "Transcribe this voice memo exactly as spoken, in the language spoken. " +
  "Return only the words, with normal punctuation. No labels, timestamps or commentary. " +
  "If there is no speech, return nothing.";

export default {
  fetch: withSupabase({ auth: "user" }, async (req, ctx) => {
    const supabase = ctx.supabase;
    let memoId: string | undefined;

    try {
      memoId = (await req.json()).memo_id;
      if (!memoId) return errorResponse("Send a memo_id.", "bad_request", 400);

      // 1. Find the memo (only works if it belongs to the caller).
      const { data: memo, error: memoError } = await supabase
        .from("memos")
        .select("id, audio_path")
        .eq("id", memoId)
        .maybeSingle();
      if (memoError) throw memoError;
      if (!memo) return errorResponse("Memo not found.", "not_found", 404);

      // 2. Download its audio.
      const { data: audio, error: downloadError } = await supabase.storage
        .from("audio")
        .download(memo.audio_path);
      if (downloadError || !audio) {
        return errorResponse("Couldn't download the memo's audio.", "audio_missing", 404);
      }

      // 3. Send it to Gemini. .m4a files are AAC audio inside an MP4 container.
      const audioBase64 = encodeBase64(new Uint8Array(await audio.arrayBuffer()));
      const transcript = await generate(secret("GEMINI_STT_MODEL"), [
        { text: PROMPT },
        { inline_data: { mime_type: "audio/mp4", data: audioBase64 } },
      ]);

      // 4. Save it.
      const { error: updateError } = await supabase
        .from("memos")
        .update({ transcript, status: "transcribed" })
        .eq("id", memoId);
      if (updateError) throw updateError;

      return Response.json({ transcript });
    } catch (error) {
      console.error("transcribe failed:", error);
      if (memoId) {
        await supabase.from("memos").update({ status: "failed" }).eq("id", memoId);
      }
      if (error instanceof GeminiError) {
        return errorResponse(error.message, error.code, error.status);
      }
      return errorResponse("Transcription failed on the server.", "server_error", 500);
    }
  }),
};

/** Errors come back as { error, code } so the app can show a helpful message. */
function errorResponse(message: string, code: string, status: number): Response {
  return Response.json({ error: message, code }, { status });
}
