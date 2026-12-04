import { FirebaseAuthError, FirebaseServiceError, verifyFirebaseToken } from "./firebase-auth.js";
import { generateGeminiReply, GeminiEmptyResponseError, GeminiProviderError, getGeminiModel } from "./gemini.js";

const ALLOWED_LANGUAGES = new Set(["ar", "fr", "en", "es"]);
const MAX_MESSAGE_CHARS = 2000;
const MAX_BODY_BYTES = 8192;
const REQUEST_BUDGET_MS = 24000;

function json(data, status, headers = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", ...headers },
  });
}

function corsHeaders(origin, env) {
  const headers = { vary: "Origin" };
  if (origin && origin === env.ALLOWED_ORIGIN) {
    headers["access-control-allow-origin"] = origin;
    headers["access-control-allow-methods"] = "POST, GET, OPTIONS";
    headers["access-control-allow-headers"] = "Authorization, Content-Type, Accept";
    headers["access-control-expose-headers"] = "X-SirSir-Request-Id";
    headers["access-control-max-age"] = "600";
  }
  return headers;
}

async function readBoundedBody(request) {
  const reader = request.body?.getReader();
  if (!reader) return "";
  const chunks = [];
  let total = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      total += value.byteLength;
      if (total > MAX_BODY_BYTES) {
        await reader.cancel();
        throw new RangeError("payload_too_large");
      }
      chunks.push(value);
    }
  } finally {
    reader.releaseLock();
  }
  const bytes = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return new TextDecoder().decode(bytes);
}

export function createWorker(deps = {}) {
  const verifyToken = deps.verifyFirebaseToken ||
    ((token, env, options) => verifyFirebaseToken(token, env, fetch, undefined, options));
  const generateReply = deps.generateGeminiReply || generateGeminiReply;

  return {
    async fetch(request, env) {
      const url = new URL(request.url);
      const origin = request.headers.get("origin");
      const headers = corsHeaders(origin, env);

      if (origin && origin !== env.ALLOWED_ORIGIN) {
        return json({ error: "origin_not_allowed" }, 403);
      }
      if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
      if (url.pathname === "/health" && request.method === "GET") {
        return json({ status: "ok" }, 200, headers);
      }
      if (url.pathname !== "/api/chat" || request.method !== "POST") {
        return json({ error: "not_found" }, 404, headers);
      }

      // Correlates the mobile response with a privacy-safe server log. Never log
      // Authorization, Firebase UID, message text, IP address, or secret values.
      const requestId = crypto.randomUUID();
      const startedAt = Date.now();
      const deadlineAt = startedAt + REQUEST_BUDGET_MS;
      let stage = "request_received";
      let failureDetails = null;
      let safeRequestDetails = {};

      const respond = (data, status) => {
        const diagnostic = {
          event: "sirsir_chat_request_completed",
          requestId,
          stage,
          outcome: status >= 500 ? "upstream_failure" : status >= 400 ? "rejected" : "success",
          httpStatus: status,
          durationMs: Math.max(0, Date.now() - startedAt),
          ...safeRequestDetails,
          ...(failureDetails || {}),
        };
        // A single structured record per chat request; values are deliberately
        // limited to non-sensitive metadata and allow-listed provider diagnostics.
        if (status >= 500) console.error("SirSir request diagnostics", diagnostic);
        else console.info("SirSir request diagnostics", diagnostic);
        return json(
          { ...data, requestId },
          status,
          { ...headers, "x-sirsir-request-id": requestId },
        );
      };
      const logFailure = (event, metadata = {}) => {
        failureDetails = { failureEvent: event, ...metadata };
      };

      const contentLength = Number(request.headers.get("content-length") || 0);
      if (contentLength > MAX_BODY_BYTES) {
        stage = "request_validation";
        logFailure("payload_too_large");
        return respond({ error: "payload_too_large" }, 413);
      }

      stage = "edge_rate_limit";
      if (env.EDGE_LIMITER) {
        const ip = request.headers.get("cf-connecting-ip") || "unknown-client";
        const edgeResult = await env.EDGE_LIMITER.limit({ key: ip });
        if (!edgeResult.success) {
          logFailure("edge_rate_limited");
          return respond({ error: "rate_limited" }, 429);
        }
      }

      stage = "firebase_token";
      const authorization = request.headers.get("authorization") || "";
      const match = /^Bearer ([^\s]+)$/.exec(authorization);
      if (!match) {
        logFailure("firebase_bearer_token_missing_or_malformed");
        return respond({ error: "unauthorized" }, 401);
      }

      let identity;
      try {
        identity = await verifyToken(match[1], env, { deadlineAt });
      } catch (error) {
        if (error instanceof FirebaseAuthError) {
          logFailure("firebase_token_rejected");
          return respond({ error: "unauthorized" }, 401);
        }
        if (error instanceof FirebaseServiceError) {
          logFailure("firebase_dependency_unavailable", {
            dependencyHttpStatus: error.httpStatus || null,
            dependencyCode: error.firebaseCode || null,
          });
          return respond({ error: "authentication_service_unavailable" }, 503);
        }
        logFailure("firebase_authentication_failed", {
          errorType: typeof error?.name === "string" ? error.name : "Error",
        });
        return respond({ error: "authentication_service_unavailable" }, 503);
      }

      stage = "user_rate_limit";
      if (env.CHAT_LIMITER) {
        const userResult = await env.CHAT_LIMITER.limit({ key: identity.uid });
        if (!userResult.success) {
          logFailure("user_rate_limited");
          return respond({ error: "rate_limited" }, 429);
        }
      }

      stage = "request_validation";
      let body;
      try {
        const raw = await readBoundedBody(request);
        body = JSON.parse(raw);
      } catch (error) {
        logFailure(error instanceof RangeError ? "payload_too_large" : "invalid_json_body");
        if (error instanceof RangeError) return respond({ error: "payload_too_large" }, 413);
        return respond({ error: "bad_request" }, 400);
      }

      const message = typeof body?.message === "string" ? body.message.trim() : "";
      const language = typeof body?.language === "string" ? body.language : "";
      safeRequestDetails = {
        language: ALLOWED_LANGUAGES.has(language) ? language : "unsupported",
        messageLength: message.length,
      };
      if (!message || message.length > MAX_MESSAGE_CHARS ||
          !ALLOWED_LANGUAGES.has(language)) {
        logFailure("request_fields_invalid");
        return respond({ error: "invalid_request" }, 400);
      }

      stage = "gemini";
      safeRequestDetails.model = getGeminiModel(env);
      try {
        const reply = await generateReply({ message, language, uid: identity.uid, env, deadlineAt });
        if (typeof reply !== "string" || !reply.trim()) {
          logFailure("gemini_empty_response");
          return respond({ error: "upstream_invalid_response" }, 502);
        }
        return respond({ reply: reply.trim() }, 200);
      } catch (error) {
        if (error instanceof GeminiEmptyResponseError) {
          logFailure("gemini_empty_response");
          return respond({ error: "upstream_invalid_response" }, 502);
        }
        if (error?.name === "AbortError" || error?.name === "TimeoutError") {
          logFailure("gemini_timeout", {
            timeoutMs: Math.min(Math.max(Number(env.GEMINI_TIMEOUT_MS) || 15000, 1000), 17000),
          });
          return respond({ error: "upstream_timeout" }, 504);
        }
        if (error instanceof GeminiProviderError) {
          logFailure("gemini_provider_rejected_request", {
            providerHttpStatus: error.httpStatus,
            providerStatus: error.providerStatus,
            providerCode: error.providerCode,
          });
          return respond({ error: "upstream_unavailable" }, 502);
        }
        logFailure("gemini_network_or_internal_error", {
          errorType: typeof error?.name === "string" ? error.name : "Error",
          // Do not log error.message: upstream libraries may include URLs or secrets.
        });
        return respond({ error: "upstream_unavailable" }, 502);
      }
    },
  };
}

export default createWorker();
