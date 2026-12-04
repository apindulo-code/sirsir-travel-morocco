// Selected from Cloudflare's current Workers AI catalog; re-check model and quotas before activation.
const DEFAULT_MODEL = "@cf/google/gemma-4-26b-a4b-it";
const PROVIDER_TIMEOUT_MS = 5000;
const MAX_REPLY_CHARS = 6000;

export class ProviderUnavailableError extends Error {
  constructor() {
    super("No AI provider is configured");
    this.name = "ProviderUnavailableError";
  }
}

export class ProviderTimeoutError extends Error {
  constructor() {
    super("AI provider timed out");
    this.name = "ProviderTimeoutError";
  }
}

export class ProviderEmptyResponseError extends Error {
  constructor() {
    super("AI provider returned an empty response");
    this.name = "ProviderEmptyResponseError";
  }
}

function systemPrompt(language) {
  return [
    "You are SirSir Travel Morocco's travel assistant.",
    "Be accurate, practical, concise and transparent.",
    "Never invent live availability, prices, schedules, visa rules, match information or bookings.",
    "For current requirements, direct the user to official sources.",
    "Do not request or expose passwords, identity documents, payment details or authentication tokens.",
    "Do not claim to have completed a booking or transaction.",
    "Reply in this language: " + language + ".",
  ].join(" ");
}

/**
 * Cloudflare Workers AI is the only adapter enabled by this first safe slice.
 * It is deliberately unavailable until the AI binding is configured on a
 * non-production preview. No API key or paid-provider fallback is supported.
 */
export async function generateAssistantReply({ message, language, env }) {
  if (env?.AI_ENABLED !== "true" || !env?.AI || typeof env.AI.run !== "function") {
    throw new ProviderUnavailableError();
  }

  const model = env.AI_MODEL || DEFAULT_MODEL;
  if (model !== DEFAULT_MODEL) throw new ProviderUnavailableError();

  let timeoutId;
  const timeout = new Promise((_, reject) => {
    timeoutId = setTimeout(() => reject(new ProviderTimeoutError()), PROVIDER_TIMEOUT_MS);
  });

  try {
    const result = await Promise.race([
      env.AI.run(model, {
        messages: [
          { role: "system", content: systemPrompt(language) },
          { role: "user", content: message },
        ],
        max_completion_tokens: 1200,
      }),
      timeout,
    ]);

    const reply = typeof result?.response === "string"
      ? result.response.trim()
      : "";
    if (!reply) throw new ProviderEmptyResponseError();
    return reply.slice(0, MAX_REPLY_CHARS);
  } finally {
    clearTimeout(timeoutId);
  }
}
