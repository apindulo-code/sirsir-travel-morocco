import test from "node:test";
import assert from "node:assert/strict";
import { createWorker } from "../src/index.js";
import {
  generateAssistantReply,
  ProviderEmptyResponseError,
  ProviderTimeoutError,
  ProviderUnavailableError,
} from "../src/provider-router.js";
import {
  assertFirebaseAccountActive,
  FirebaseAuthError,
  FirebaseServiceError,
  lookupFirebaseAccount,
  verifyFirebaseToken,
} from "../src/firebase-auth.js";

const env = {
  ALLOWED_ORIGIN: "https://app.example.com",
  FIREBASE_PROJECT_ID: "sirsir-travel-morocco",
  FIREBASE_WEB_API_KEY: "test-web-api-key",
};

function request(path, { method = "POST", headers = {}, body } = {}) {
  return new Request(`https://worker.example.com${path}`, {
    method,
    headers: new Headers(headers),
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

function harness(overrides = {}) {
  const calls = { verify: 0, generate: 0 };
  const worker = createWorker({
    verifyFirebaseToken: async (token) => {
      calls.verify++;
      if (token !== "valid-session-token") throw new FirebaseAuthError("invalid token");
      return { uid: "firebase-user-1" };
    },
    generateAssistantReply: async ({ message, language }) => {
      calls.generate++;
      assert.ok(message);
      assert.ok(["ar", "fr", "en", "es"].includes(language));
      return "Test travel reply";
    },
    ...overrides,
  });
  return { worker, calls };
}

test("Firebase account status rejects missing, mismatched and disabled users", () => {
  const payload = { sub: "user-1", auth_time: 100 };
  assert.throws(() => assertFirebaseAccountActive(undefined, payload));
  assert.throws(() => assertFirebaseAccountActive({ localId: "other" }, payload));
  assert.throws(() => assertFirebaseAccountActive({ localId: "user-1", disabled: true }, payload));
  assert.doesNotThrow(() => assertFirebaseAccountActive({ localId: "user-1" }, payload));
});

test("Firebase validSince rejects revoked sessions and accepts later sign-ins", () => {
  const user = { localId: "user-1", validSince: "101" };
  assert.throws(() => assertFirebaseAccountActive(user, { sub: "user-1", auth_time: 100 }));
  assert.doesNotThrow(() => assertFirebaseAccountActive(user, { sub: "user-1", auth_time: 102 }));
});

test("Firebase account lookup timeout aborts the underlying request", async () => {
  let observedSignal;
  await assert.rejects(
    lookupFirebaseAccount("token", {
      FIREBASE_WEB_API_KEY: "test-key",
      FIREBASE_LOOKUP_TIMEOUT_MS: "1000",
    }, (_url, options) => {
      observedSignal = options.signal;
      return new Promise((resolve, reject) => {
        options.signal.addEventListener("abort", () => {
          const error = new Error("aborted");
          error.name = "AbortError";
          reject(error);
        }, { once: true });
      });
    }, { sub: "user-1", auth_time: 100 }),
    (error) => error instanceof FirebaseServiceError && /timed out/.test(error.message),
  );
  assert.ok(observedSignal);
  assert.equal(observedSignal.aborted, true);
});

test("Firebase credential rejection returns 401 while dependency failures return 503", async () => {
  const invalidWorker = createWorker({
    verifyFirebaseToken: async () => { throw new FirebaseAuthError("invalid token"); },
  });
  const invalid = await invalidWorker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer invalid-session-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(invalid.status, 401);
  assert.equal((await invalid.json()).error, "unauthorized");

  const unavailableWorker = createWorker({
    verifyFirebaseToken: async () => { throw new FirebaseServiceError("Firebase unavailable"); },
  });
  const unavailable = await unavailableWorker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-session-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(unavailable.status, 503);
  assert.equal((await unavailable.json()).error, "authentication_service_unavailable");
});

test("health endpoint is public", async () => {
  const { worker } = harness();
  const response = await worker.fetch(request("/health", { method: "GET" }), env);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: "ok" });
});

test("browser origin outside allowlist is rejected", async () => {
  const { worker, calls } = harness();
  const response = await worker.fetch(request("/api/chat", {
    headers: { origin: "https://evil.example", authorization: "Bearer valid-session-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(response.status, 403);
  assert.equal(calls.verify, 0);
});

test("native request without Origin still requires Firebase authentication", async () => {
  const { worker, calls } = harness();
  const response = await worker.fetch(request("/api/chat", {
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(response.status, 401);
  assert.equal(calls.verify, 0);
});

test("valid authenticated chat returns stable Flutter response contract", async () => {
  const { worker, calls } = harness();
  const response = await worker.fetch(request("/api/chat", {
    headers: {
      origin: env.ALLOWED_ORIGIN,
      authorization: "Bearer valid-session-token",
      "content-type": "application/json",
    },
    body: { message: "Plan a trip", language: "en" },
  }), env);
  assert.equal(response.status, 200);
  const responseBody = await response.json();
  assert.equal(responseBody.reply, "Test travel reply");
  assert.ok(responseBody.requestId);
  assert.equal(response.headers.get("x-sirsir-request-id"), responseBody.requestId);
  assert.equal(response.headers.get("access-control-allow-origin"), env.ALLOWED_ORIGIN);
  assert.equal(calls.verify, 1);
  assert.equal(calls.generate, 1);
});

test("invalid token is rejected before provider invocation", async () => {
  const { worker, calls } = harness();
  const response = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer invalid-session-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(response.status, 401);
  assert.equal(calls.generate, 0);
});

test("unsupported language and oversized messages are rejected", async () => {
  const { worker, calls } = harness();
  const headers = { authorization: "Bearer valid-session-token" };
  const invalidLanguage = await worker.fetch(request("/api/chat", {
    headers, body: { message: "Hello", language: "de" },
  }), env);
  assert.equal(invalidLanguage.status, 400);
  const longMessage = await worker.fetch(request("/api/chat", {
    headers, body: { message: "x".repeat(2001), language: "en" },
  }), env);
  assert.equal(longMessage.status, 400);
  assert.equal(calls.generate, 0);
});

test("oversized raw request body is rejected", async () => {
  const { worker, calls } = harness();
  const response = await worker.fetch(new Request("https://worker.example.com/api/chat", {
    method: "POST",
    headers: { authorization: "Bearer valid-session-token" },
    body: "x".repeat(9000),
  }), env);
  assert.equal(response.status, 413);
  assert.equal(calls.generate, 0);
});

test("edge and per-user rate limiters reject before provider invocation", async () => {
  const { worker, calls } = harness();
  const edgeLimited = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-session-token", "cf-connecting-ip": "203.0.113.8" },
    body: { message: "Hello", language: "en" },
  }), { ...env, EDGE_LIMITER: { limit: async () => ({ success: false }) } });
  assert.equal(edgeLimited.status, 429);

  let key;
  const userLimited = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-session-token" },
    body: { message: "Hello", language: "en" },
  }), { ...env, CHAT_LIMITER: { limit: async ({ key: value }) => { key = value; return { success: false }; } } });
  assert.equal(userLimited.status, 429);
  assert.equal(key, "firebase-user-1");
  assert.equal(calls.generate, 0);
});

test("no provider binding fails closed without calling an external service", async () => {
  const { worker, calls } = harness({ generateAssistantReply: generateAssistantReply });
  const response = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-session-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(response.status, 503);
  assert.equal((await response.json()).error, "assistant_unavailable");
  assert.equal(calls.generate, 0);
});

test("Workers AI binding remains disabled unless explicitly enabled", async () => {
  let calls = 0;
  await assert.rejects(
    generateAssistantReply({
      message: "Hello",
      language: "en",
      env: { AI: { run: async () => { calls++; return { response: "not allowed" }; } } },
    }),
    (error) => error instanceof ProviderUnavailableError,
  );
  assert.equal(calls, 0);
});

test("Workers AI adapter uses only the fixed allowlisted model and normalized reply", async () => {
  const calls = [];
  const reply = await generateAssistantReply({
    message: "How do I get to Tangier?",
    language: "en",
    env: {
      AI_ENABLED: "true",
      AI: { run: async (model, input) => {
        calls.push({ model, input });
        return { response: "Take the train." };
      } },
    },
  });
  assert.equal(reply, "Take the train.");
  assert.equal(calls.length, 1);
  assert.equal(calls[0].model, "@cf/google/gemma-4-26b-a4b-it");
  assert.equal(calls[0].input.messages[1].content, "How do I get to Tangier?");
});

test("Workers AI adapter rejects unapproved model overrides", async () => {
  await assert.rejects(
    generateAssistantReply({ message: "Hello", language: "en", env: {
      AI_ENABLED: "true",
      AI: { run: async () => ({ response: "no" }) },
      AI_MODEL: "@cf/other/model",
    } }),
    (error) => error instanceof ProviderUnavailableError,
  );
});

test("Workers AI adapter maps empty replies to a safe typed error", async () => {
  await assert.rejects(
    generateAssistantReply({ message: "Hello", language: "en", env: {
      AI_ENABLED: "true",
      AI: { run: async () => ({ response: " " }) },
    } }),
    (error) => error instanceof ProviderEmptyResponseError,
  );
});

test("Workers AI adapter enforces provider timeout", async () => {
  await assert.rejects(
    generateAssistantReply({ message: "Hello", language: "en", env: {
      AI_ENABLED: "true",
      AI: { run: async () => new Promise(() => {}) },
    } }),
    (error) => error instanceof ProviderTimeoutError,
  );
});

function authenticatedWorkerWithMockAi(aiRun) {
  const worker = createWorker({
    verifyFirebaseToken: async () => ({ uid: "firebase-user-1" }),
  });
  const workerEnv = {
    ...env,
    AI_ENABLED: "true",
    AI: { run: aiRun },
  };
  const chatRequest = request("/api/chat", {
    headers: { authorization: "Bearer valid-session-token" },
    body: { message: "Plan a trip", language: "en" },
  });
  return { worker, workerEnv, chatRequest };
}

test("Worker maps mocked Workers AI success through the real adapter", async () => {
  let calls = 0;
  const { worker, workerEnv, chatRequest } = authenticatedWorkerWithMockAi(async () => {
    calls++;
    return { response: "Take the train." };
  });
  const response = await worker.fetch(chatRequest, workerEnv);
  assert.equal(response.status, 200);
  assert.equal((await response.json()).reply, "Take the train.");
  assert.equal(calls, 1);
});

test("Worker maps real adapter timeout to HTTP 504", async () => {
  const { worker, workerEnv, chatRequest } = authenticatedWorkerWithMockAi(
    () => new Promise(() => {}),
  );
  const response = await worker.fetch(chatRequest, workerEnv);
  assert.equal(response.status, 504);
  assert.equal((await response.json()).error, "upstream_timeout");
});

test("Worker maps real adapter empty reply to HTTP 502", async () => {
  const { worker, workerEnv, chatRequest } = authenticatedWorkerWithMockAi(
    async () => ({ response: "   " }),
  );
  const response = await worker.fetch(chatRequest, workerEnv);
  assert.equal(response.status, 502);
  assert.equal((await response.json()).error, "upstream_invalid_response");
});

test("Worker distinguishes provider quota exhaustion from other failures", async () => {
  const worker = createWorker({
    verifyFirebaseToken: async () => ({ uid: "firebase-user-1" }),
    generateAssistantReply: async () => {
      const error = new Error("private provider detail must not be returned");
      error.status = 429;
      throw error;
    },
  });
  const response = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-session-token" },
    body: { message: "Plan a trip", language: "en" },
  }), env);
  assert.equal(response.status, 429);
  assert.equal((await response.json()).error, "provider_quota_exceeded");
});

test("diagnostics never contain message text, Firebase UID, token or provider secrets", async () => {
  const originalInfo = console.info;
  const originalError = console.error;
  const records = [];
  console.info = (...args) => records.push(args);
  console.error = (...args) => records.push(args);
  try {
    const { worker } = harness();
    const response = await worker.fetch(request("/api/chat", {
      headers: { authorization: "Bearer valid-session-token" },
      body: { message: "PRIVATE TEST MESSAGE", language: "ar" },
    }), env);
    assert.equal(response.status, 200);
    const logText = JSON.stringify(records);
    assert.match(logText, /sirsir_chat_request_completed/);
    assert.doesNotMatch(logText, /PRIVATE TEST MESSAGE|valid-session-token|firebase-user-1|test-web-api-key/);
  } finally {
    console.info = originalInfo;
    console.error = originalError;
  }
});

test("JWKS retrieval failures are service errors while JWT validation failures are auth errors", async () => {
  const config = { FIREBASE_PROJECT_ID: "sirsir-travel-morocco", FIREBASE_WEB_API_KEY: "test-key" };
  await assert.rejects(
    verifyFirebaseToken("token", config, fetch, async () => { throw new TypeError("network unavailable"); }),
    (error) => error instanceof FirebaseServiceError,
  );
  await assert.rejects(
    verifyFirebaseToken("token", config, fetch, async () => {
      const error = new Error("bad signature");
      error.code = "ERR_JWS_SIGNATURE_VERIFICATION_FAILED";
      throw error;
    }),
    (error) => error instanceof FirebaseAuthError,
  );
});

test("Firebase API key restrictions remain dependency failures", async () => {
  await assert.rejects(
    lookupFirebaseAccount("token", { FIREBASE_WEB_API_KEY: "restricted-key", FIREBASE_LOOKUP_TIMEOUT_MS: "1000" },
      async () => new Response(JSON.stringify({ error: { message: "API_KEY_SERVICE_BLOCKED" } }), { status: 403 }),
      { sub: "user-1", auth_time: 100 }),
    (error) => error instanceof FirebaseServiceError,
  );
});

test("recognized Firebase token rejection remains an authentication error", async () => {
  await assert.rejects(
    lookupFirebaseAccount("token", { FIREBASE_WEB_API_KEY: "test-key", FIREBASE_LOOKUP_TIMEOUT_MS: "1000" },
      async () => new Response(JSON.stringify({ error: { message: "INVALID_ID_TOKEN" } }), { status: 400 }),
      { sub: "user-1", auth_time: 100 }),
    (error) => error instanceof FirebaseAuthError,
  );
});
