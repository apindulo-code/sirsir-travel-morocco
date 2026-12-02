const DEFAULT_MODEL = "gemini-3.8-flash";
const MAX_ATTEMPTS = 3;
const RETRYABLE_HTTP_STATUSES = new Set([500, 502, 503, 504]);

export function getGeminiModel(env = {}) {
  return env.GEMINI_MODEL || DEFAULT_MODEL;
}

export class GeminiProviderError extends Error {
  constructor({ httpStatus, providerStatus = null, providerCode = null }) {
    super("Gemini provider request failed");
    this.name = "GeminiProviderError";
    this.httpStatus = Number.isInteger(httpStatus) ? httpStatus : 0;
    this.providerStatus = typeof providerStatus === "string" &&
      /^[A-Z0-9_]{1,64}$/.test(providerStatus) ? providerStatus : null;
    this.providerCode = Number.isInteger(providerCode) ? providerCode : null;
  }
}

export class GeminiEmptyResponseError extends Error {
  constructor() {
    super("Gemini returned an empty response");
    this.name = "GeminiEmptyResponseError";
  }
}

export async function generateGeminiReply({ message, language, env, fetchImpl = fetch }) {
  if (!env.GEMINI_API_KEY) throw new Error("Gemini secret is not configured");
  const model = getGeminiModel(env);
  const endpoint = new URL(
    `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`,
  );

  const controller = new AbortController();
  const timeoutMs = Math.min(
    Math.max(Number(env.GEMINI_TIMEOUT_MS) || 30000, 1000),
    55000,
  );
  const timer = setTimeout(() => controller.abort(), timeoutMs);

  try {
    const requestOptions = {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-goog-api-key": env.GEMINI_API_KEY,
      },
      signal: controller.signal,
      body: JSON.stringify({
        systemInstruction: {
          parts: [{
            text: "You are SirSir Travel Morocco's travel assistant. Be accurate, practical and transparent. Never invent live availability, prices, schedules, visa rules or bookings. Direct users to official sources for current requirements. Answer in the requested language: " + language + ". Do not request or expose passwords, identity documents, payment details or authentication tokens.",
          }],
        },
        contents: [{ role: "user", parts: [{ text: message }] }],
        generationConfig: { temperature: 0.4, maxOutputTokens: 2048 },
      }),
    };

    let response;
    for (let attempt = 0; attempt < MAX_ATTEMPTS; attempt += 1) {
      response = await fetchImpl(endpoint, requestOptions);

      if (response.ok || !RETRYABLE_HTTP_STATUSES.has(response.status) ||
          attempt === MAX_ATTEMPTS - 1) {
        break;
      }

      // Discard the transient error body before retrying; never log provider content.
      try {
        await response.body?.cancel();
      } catch {
        // A failed body cancellation must not hide the original transient status.
      }

      const backoffMs = 200 * (2 ** attempt) + Math.floor(Math.random() * 100);
      await new Promise((resolve) => setTimeout(resolve, backoffMs));
      if (controller.signal.aborted) {
        throw new DOMException("The operation was aborted.", "AbortError");
      }
    }

    if (!response.ok) {
      let providerError = null;
      try {
        providerError = (await response.json())?.error || null;
      } catch {
        // Keep non-JSON provider responses opaque; never log their body.
      }
      throw new GeminiProviderError({
        httpStatus: response.status,
        providerStatus: providerError?.status,
        providerCode: providerError?.code,
      });
    }

    const data = await response.json();
    const reply = data?.candidates?.[0]?.content?.parts
      ?.map((part) => typeof part.text === "string" ? part.text : "")
      .join("")
      .trim();
    if (!reply) throw new GeminiEmptyResponseError();
    return reply;
  } finally {
    clearTimeout(timer);
  }
}
