import { FirebaseAuthError, FirebaseServiceError, verifyFirebaseToken } from "./firebase-auth.js";
import { generateGeminiReply, GeminiProviderError } from "./gemini.js";

const ALLOWED_LANGUAGES = new Set(["ar", "fr", "en", "es"]);
const MAX_MESSAGE_CHARS = 2000;
const MAX_BODY_BYTES = 8192;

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
  const verifyToken = deps.verifyFirebaseToken || verifyFirebaseToken;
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
      // the Authorization header, Firebase UID, message, IP address or secrets.
      const requestId = crypto.randomUUID();
      const respond = (data, status) => json(
        { ...data, requestId },
        status,
        { ...headers, "x-sirsir-request-id": requestId },
      );
      let stage = "request_received";
      const logFailure = (name, metadata = {}) => {
        console.error(name, { requestId, stage, ...metadata });
      };

      const contentLength = Number(request.headers.get("content-length") || 0);
      if (contentLength > MAX_BODY_BYTES) return respond({ error: "payload_too_large" }, 413);

      stage = "edge_rate_limit";
      if (env.EDGE_LIMITER) {
        const ip = request.headers.get("cf-connecting-ip") || "unknown-client";
        const edgeResult = await env.EDGE_LIMITER.limit({ key: ip });
        if (!edgeResult.success) return respond({ error: "rate_limited" }, 429);
      }

      stage = "firebase_token";
      const authorization = request.headers.get("authorization") || "";
      const match = /^Bearer ([^\\s]+)$/.exec(authorization);
      if (!match) return respond({ error: "unauthorized" }, 401);

      let identity;
      try {
        identity = await verifyToken(match[1], env);
      } catch (error) {
        if (error instanceof FirebaseAuthError) {
          logFailure("SirSir Firebase token rejected");
          return respond({ error: "unauthorized" }, 401);
        }
        if (error instanceof FirebaseServiceError) {
          logFailure("SirSir Firebase dependency unavailable", {
            dependencyStatus: error.httpStatus || null,
            dependencyCode: error.firebaseCode || null,
          });
          return respond({ error: "authentication_service_unavailable" }, 503);
        }
        logFailure("SirSir Firebase authentication failed", {
          errorType: typeof error?.name === "string" ? error.name : "Error",
        });
        return respond({ error: "authentication_service_unavailable" }, 503);
      }

      stage = "user_rate_limit";
      if (env.CHAT_LIMITER) {
        const userResult = await env.CHAT_LIMITER.limit({ key: identity.uid });
        if (!userResult.success) return respond({ error: "rate_limited" }, 429);
      }

      stage = "request_validation";
      let body;
      try {
        const raw = await readBoundedBody(request);
        body = JSON.parse(raw);
      } catch (error) {
        if (error instanceof RangeError) return respond({ error: "payload_too_large" }, 413);
        return respond({ error: "bad_request" }, 400);
      }

      const message = typeof body?.message === "string" ? body.message.trim() : "";
      const language = typeof body?.language === "string" ? body.language : "";
      if (!message || message.length > MAX_MESSAGE_CHARS ||
          !ALLOWED_LANGUAGES.has(language)) {
        return respond({ error: "invalid_request" }, 400);
      }

      stage = "gemini";
      try {
        const reply = await generateReply({ message, language, uid: identity.uid, env });
        if (typeof reply !== "string" || !reply.trim()) {
          logFailure("SirSir Gemini returned an empty response");
          return respond({ error: "upstream_invalid_response" }, 502);
        }
        console.info("SirSir AI request succeeded", { requestId, stage: "complete" });
        return respond({ reply: reply.trim() }, 200);
      } catch (error) {
        if (error?.name === "AbortError" || error?.name === "TimeoutError") {
          logFailure("SirSir Gemini request timed out");
          return respond({ error: "upstream_timeout" }, 504);
        }
        if (error instanceof GeminiProviderError) {
          logFailure("SirSir Gemini provider rejected the request", {
            providerHttpStatus: error.httpStatus,
            providerStatus: error.providerStatus,
            providerCode: error.providerCode,
          });
          return respond({ error: "upstream_unavailable" }, 502);
        }
        logFailure("SirSir AI provider request failed", {
          errorType: typeof error?.name === "string" ? error.name : "Error",
        });
        return respond({ error: "upstream_unavailable" }, 502);
      }
    },
  };
}

export default createWorker();
