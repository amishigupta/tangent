// A small helper for calling Google's Gemini API from our Edge Functions.
// Used by transcribe now, and by route-memo and rebuild-idea later.
//
// The API key and model names are Edge Function "secrets": settings stored on Supabase,
// never in the app or in this code.

const GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models";

/** An error with a short code the app can show nicely, e.g. "rate_limited". */
export class GeminiError extends Error {
  constructor(message: string, public code: string, public status = 502) {
    super(message);
  }
}

/** Reads a required secret, with a clear message if it's missing. */
export function secret(name: string): string {
  const value = Deno.env.get(name);
  if (!value) {
    throw new GeminiError(`The ${name} secret isn't set on Supabase.`, "missing_secret", 500);
  }
  return value;
}

/** One piece of a request: some text, or a file (like audio) sent inline. */
export type Part =
  | { text: string }
  | { inline_data: { mime_type: string; data: string } };

/**
 * Sends parts to a Gemini model and returns the text it writes back.
 * Pass a JSON schema to make it answer in exactly that JSON shape.
 */
export async function generate(
  model: string,
  parts: Part[],
  options: { jsonSchema?: unknown; temperature?: number } = {},
): Promise<string> {
  const generationConfig: Record<string, unknown> = {
    temperature: options.temperature ?? 0,
  };
  if (options.jsonSchema) {
    generationConfig.responseMimeType = "application/json";
    generationConfig.responseJsonSchema = options.jsonSchema;
  }

  const body = JSON.stringify({ contents: [{ role: "user", parts }], generationConfig });

  // When Gemini is busy (status 503 or 500): wait 2 seconds and try once more.
  // If it's still busy and a backup model is set (the GEMINI_FALLBACK_MODEL secret), try that instead.
  let response = await callGemini(model, body);
  if (isBusy(response)) {
    console.warn(`${model} busy (status ${response.status}); retrying in 2s`);
    await response.body?.cancel();
    await new Promise((resolve) => setTimeout(resolve, 2000));
    response = await callGemini(model, body);
  }
  const fallback = Deno.env.get("GEMINI_FALLBACK_MODEL");
  if (isBusy(response) && fallback && fallback !== model) {
    console.warn(`${model} still busy; switching to backup model ${fallback}`);
    await response.body?.cancel();
    model = fallback;
    response = await callGemini(model, body);
  }

  if (!response.ok) {
    const details = await response.text();
    console.error(`Gemini error ${response.status}: ${details}`);
    if (response.status === 429) {
      throw new GeminiError("Daily or per-minute AI limit reached. Try again later.", "rate_limited", 429);
    }
    if (response.status === 503 || response.status === 500) {
      throw new GeminiError("Gemini is busy right now. Try again in a minute.", "gemini_busy", 503);
    }
    if (response.status === 404) {
      throw new GeminiError(`Gemini doesn't recognise the model "${model}". Check the model secret.`, "bad_model");
    }
    if (response.status === 400 || response.status === 403) {
      throw new GeminiError(`Gemini rejected the request: ${details.slice(0, 300)}`, "gemini_rejected");
    }
    throw new GeminiError(`Gemini failed with status ${response.status}.`, "gemini_failed");
  }

  const result = await response.json();
  const text = (result.candidates?.[0]?.content?.parts ?? [])
    .map((part: { text?: string }) => part.text ?? "")
    .join("");
  return text.trim();
}

/** Gemini answers 503 (or sometimes 500) when it's overloaded. */
function isBusy(response: Response): boolean {
  return response.status === 503 || response.status === 500;
}

/** One request to Gemini's generateContent endpoint. */
function callGemini(model: string, body: string): Promise<Response> {
  return fetch(`${GEMINI_URL}/${model}:generateContent`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-goog-api-key": secret("GEMINI_API_KEY"),
    },
    body,
  });
}
