const DEFAULT_MODEL = "gemini-3.8-flash";
const MAX_ATTEMPTS = 3;
const RETRYABLE_HTTP_STATUSES = new Set([500, 502, 503, 504]);
const DEFAULT_TOTAL_TIMEOUT_MS = 15000;
const MAX_TOTAL_TIMEOUT_MS = 17000;
const MAX_ATTEMPT_TIMEOUT_MS = 6500;
const MAX_RETRY_AFTER_MS = 3000;
const RESPONSE_RESERVE_MS = 1000;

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

function timeoutError() {
  return new DOMException("The Gemini request timed out.", "TimeoutError");
}

function parseRetryAfterMs(value, now = Date.now()) {
  if (typeof value !== "string" || !value.trim()) return null;
  const trimmed = value.trim();
  if (/^\d+(?:\.\d+)?$/.test(trimmed)) {
    const seconds = Number(trimmed);
    return Number.isFinite(seconds) ? Math.max(0, Math.ceil(seconds * 1000)) : null;
  }
  const date = Date.parse(trimmed);
  return Number.isFinite(date) ? Math.max(0, date - now) : null;
}

function sleepWithinDeadline(delayMs, deadlineAt) {
  const remainingMs = deadlineAt - Date.now() - RESPONSE_RESERVE_MS;
  if (delayMs >= remainingMs) throw timeoutError();
  return new Promise((resolve, reject) => {
    const timer = setTimeout(resolve, delayMs);
    const deadlineTimer = setTimeout(() => {
      clearTimeout(timer);
      reject(timeoutError());
    }, Math.max(0, remainingMs));
  });
}

function providerErrorFromResponse(response) {
  return response.json().catch(() => null).then((body) => {
    const providerError = body?.error || null;
    return new GeminiProviderError({
      httpStatus: response.status,
      providerStatus: providerError?.status,
      providerCode: providerError?.code,
    });
  });
}

export async function generateGeminiReply({
  message,
  language,
  env,
  fetchImpl = fetch,
  deadlineAt = Date.now() + 24000,
}) {
  if (!env.GEMINI_API_KEY) throw new Error("Gemini secret is not configured");
  const model = getGeminiModel(env);
  const endpoint = new URL(
    `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`,
  );

  const configuredTimeout = Number(env.GEMINI_TIMEOUT_MS);
  const totalTimeoutMs = Math.min(
    Math.max(Number.isFinite(configuredTimeout) && configuredTimeout > 0
      ? configuredTimeout : DEFAULT_TOTAL_TIMEOUT_MS, 1000),
    MAX_TOTAL_TIMEOUT_MS,
  );
  const ownDeadline = Math.min(deadlineAt, Date.now() + totalTimeoutMs);
  const requestBody = JSON.stringify({
    systemInstruction: {
      parts: [{
        text: "You are SirSir Travel Morocco's travel assistant. Be accurate, practical and transparent. Never invent live availability, prices, schedules, visa rules or bookings. Direct users to official sources for current requirements. Answer in the requested language: " + language + ". Do not request or expose passwords, identity documents, payment details or authentication tokens.",
      }],
    },
    contents: [{ role: "user", parts: [{ text: message }] }],
    generationConfig: { temperature: 0.4, maxOutputTokens: 2048 },
  });

  let lastProviderResponse = null;
  for (let attempt = 0; attempt < MAX_ATTEMPTS; attempt += 1) {
    const remainingMs = ownDeadline - Date.now() - RESPONSE_RESERVE_MS;
    if (remainingMs <= 0) throw timeoutError();

    const controller = new AbortController();
    const attemptTimeoutMs = Math.min(MAX_ATTEMPT_TIMEOUT_MS, remainingMs);
    const timer = setTimeout(() => controller.abort(), attemptTimeoutMs);
    let response;
    let networkError = null;
    try {
      response = await fetchImpl(endpoint, {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "x-goog-api-key": env.GEMINI_API_KEY,
        },
        signal: controller.signal,
        body: requestBody,
      });
    } catch (error) {
      if (controller.signal.aborted || error?.name === "AbortError" ||
          error?.name === "TimeoutError") {
        throw timeoutError();
      }
      if (!(error instanceof TypeError) || attempt === MAX_ATTEMPTS - 1) {
        throw new Error("Gemini network request failed");
      }
      networkError = error;
    } finally {
      clearTimeout(timer);
    }

    if (networkError) {
      const delayMs = 250 * (2 ** attempt);
      await sleepWithinDeadline(delayMs, ownDeadline);
      continue;
    }

    if (response.ok) {
      const data = await response.json();
      const reply = data?.candidates?.[0]?.content?.parts
        ?.map((part) => typeof part.text === "string" ? part.text : "")
        .join("")
        .trim();
      if (!reply) throw new GeminiEmptyResponseError();
      return reply;
    }

    if (!RETRYABLE_HTTP_STATUSES.has(response.status) || attempt === MAX_ATTEMPTS - 1) {
      throw await providerErrorFromResponse(response);
    }

    lastProviderResponse = response;
    const retryAfterMs = parseRetryAfterMs(response.headers.get("retry-after"));
    try {
      await response.body?.cancel();
    } catch {
      // Preserve the original provider status if body cancellation fails.
    }

    const remainingForRetry = ownDeadline - Date.now() - RESPONSE_RESERVE_MS;
    const exponentialBackoffMs = 250 * (2 ** attempt);
    const delayMs = retryAfterMs === null
      ? exponentialBackoffMs
      : Math.max(exponentialBackoffMs, retryAfterMs);

    if (delayMs > MAX_RETRY_AFTER_MS || delayMs >= remainingForRetry) {
      throw await providerErrorFromResponse(lastProviderResponse);
    }
    await sleepWithinDeadline(delayMs, ownDeadline);
  }

  if (lastProviderResponse) throw await providerErrorFromResponse(lastProviderResponse);
  throw timeoutError();
}
