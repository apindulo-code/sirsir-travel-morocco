import test from "node:test";
import assert from "node:assert/strict";
import { createWorker } from "../src/index.js";
import { generateGeminiReply, GeminiEmptyResponseError, GeminiProviderError, getGeminiModel } from "../src/gemini.js";
import { assertFirebaseAccountActive, FirebaseAuthError, FirebaseServiceError, lookupFirebaseAccount, verifyFirebaseToken } from "../src/firebase-auth.js";

const env = {
  ALLOWED_ORIGIN: "https://app.example.com",
  FIREBASE_PROJECT_ID: "sirsir-travel-morocco",
  FIREBASE_WEB_API_KEY: "test-web-api-key",
  GEMINI_API_KEY: "test-gemini-key",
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
      if (token !== "valid-token") throw new FirebaseAuthError("invalid token");
      return { uid: "firebase-user-1" };
    },
    generateGeminiReply: async ({ message, language, uid }) => {
      calls.generate++;
      assert.equal(uid, "firebase-user-1");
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


test("Firebase accounts lookup timeout aborts the underlying request", async () => {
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
    (error) => error instanceof FirebaseServiceError &&
      /timed out/.test(error.message),
  );
  assert.ok(observedSignal);
  assert.equal(observedSignal.aborted, true);
});

test("Firebase credential rejection returns 401 while Firebase dependency failures return 503", async () => {
  const invalidWorker = createWorker({
    verifyFirebaseToken: async () => { throw new FirebaseAuthError("invalid token"); },
  });
  const invalid = await invalidWorker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer invalid-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(invalid.status, 401);
  const invalidBody = await invalid.json();
  assert.equal(invalidBody.error, "unauthorized");
  assert.ok(invalidBody.requestId);
  assert.equal(invalid.headers.get("x-sirsir-request-id"), invalidBody.requestId);

  const unavailableWorker = createWorker({
    verifyFirebaseToken: async () => { throw new FirebaseServiceError("Firebase unavailable"); },
  });
  const unavailable = await unavailableWorker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(unavailable.status, 503);
  const unavailableBody = await unavailable.json();
  assert.equal(unavailableBody.error, "authentication_service_unavailable");
  assert.ok(unavailableBody.requestId);
  assert.equal(unavailable.headers.get("x-sirsir-request-id"), unavailableBody.requestId);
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
    headers: { origin: "https://evil.example", authorization: "Bearer valid-token" },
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

test("invalid Firebase token is rejected before Gemini", async () => {
  const { worker, calls } = harness();
  const response = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer invalid-token" },
    body: { message: "Hello", language: "en" },
  }), env);
  assert.equal(response.status, 401);
  assert.equal(calls.generate, 0);
});

test("valid authenticated chat returns the stable Flutter response contract", async () => {
  const { worker, calls } = harness();
  const response = await worker.fetch(request("/api/chat", {
    headers: {
      origin: env.ALLOWED_ORIGIN,
      authorization: "Bearer valid-token",
      "content-type": "application/json",
    },
    body: { message: "Plan a trip", language: "en" },
  }), env);
  assert.equal(response.status, 200);
  const responseBody = await response.json();
  assert.deepEqual(responseBody.reply, "Test travel reply");
  assert.ok(responseBody.requestId);
  assert.equal(response.headers.get("x-sirsir-request-id"), responseBody.requestId);
  assert.equal(response.headers.get("access-control-expose-headers"), "X-SirSir-Request-Id");
  assert.equal(response.headers.get("access-control-allow-origin"), env.ALLOWED_ORIGIN);
  assert.equal(calls.verify, 1);
  assert.equal(calls.generate, 1);
});

test("unsupported language and oversized messages are rejected", async () => {
  const { worker, calls } = harness();
  const headers = { authorization: "Bearer valid-token" };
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
    headers: { authorization: "Bearer valid-token" },
    body: "x".repeat(9000),
  }), env);
  assert.equal(response.status, 413);
  assert.equal(calls.generate, 0);
});

test("edge rate limiter rejects abusive IP traffic before Firebase lookup", async () => {
  const { worker, calls } = harness();
  const limitedEnv = {
    ...env,
    EDGE_LIMITER: { limit: async () => ({ success: false }) },
  };
  const response = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-token", "cf-connecting-ip": "203.0.113.8" },
    body: { message: "Hello", language: "en" },
  }), limitedEnv);
  assert.equal(response.status, 429);
  assert.equal(calls.verify, 0);
});

test("per-user rate limiter uses the verified Firebase uid", async () => {
  const { worker, calls } = harness();
  let rateLimitKey;
  const limitedEnv = {
    ...env,
    CHAT_LIMITER: {
      limit: async ({ key }) => {
        rateLimitKey = key;
        return { success: false };
      },
    },
  };
  const response = await worker.fetch(request("/api/chat", {
    headers: { authorization: "Bearer valid-token" },
    body: { message: "Hello", language: "en" },
  }), limitedEnv);
  assert.equal(response.status, 429);
  assert.equal(rateLimitKey, "firebase-user-1");
  assert.equal(calls.verify, 1);
  assert.equal(calls.generate, 0);
});


test("JWKS retrieval failures are service errors while JWT validation failures are auth errors", async () => {
  const config = {
    FIREBASE_PROJECT_ID: "sirsir-travel-morocco",
    FIREBASE_WEB_API_KEY: "test-key",
  };
  await assert.rejects(
    verifyFirebaseToken("token", config, fetch, async () => {
      throw new TypeError("network unavailable");
    }),
    (error) => error instanceof FirebaseServiceError &&
      /signing-key service/.test(error.message),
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

test("Firebase API key restrictions return a service error, not an authentication error", async () => {
  await assert.rejects(
    lookupFirebaseAccount("token", {
      FIREBASE_WEB_API_KEY: "restricted-key",
      FIREBASE_LOOKUP_TIMEOUT_MS: "1000",
    }, async () => new Response(JSON.stringify({
      error: { message: "API_KEY_SERVICE_BLOCKED" },
    }), { status: 403 }), { sub: "user-1", auth_time: 100 }),
    (error) => error instanceof FirebaseServiceError,
  );
});

test("recognized Firebase token rejection remains an authentication error", async () => {
  await assert.rejects(
    lookupFirebaseAccount("token", {
      FIREBASE_WEB_API_KEY: "test-key",
      FIREBASE_LOOKUP_TIMEOUT_MS: "1000",
    }, async () => new Response(JSON.stringify({
      error: { message: "INVALID_ID_TOKEN" },
    }), { status: 400 }), { sub: "user-1", auth_time: 100 }),
    (error) => error instanceof FirebaseAuthError,
  );
});

test("JOSE JWKS retrieval errors remain service failures while token errors remain auth failures", async () => {
  const config = {
    FIREBASE_PROJECT_ID: "sirsir-travel-morocco",
    FIREBASE_WEB_API_KEY: "test-key",
  };
  for (const code of ["ERR_JWKS_TIMEOUT", "ERR_JWKS_INVALID", "ERR_JOSE_GENERIC"]) {
    await assert.rejects(
      verifyFirebaseToken("token", config, fetch, async () => {
        const error = new Error("JWKS dependency failure");
        error.code = code;
        throw error;
      }),
      (error) => error instanceof FirebaseServiceError &&
        error.cause?.code === code,
      `Expected ${code} to remain a service failure`,
    );
  }

  for (const code of ["ERR_JWT_EXPIRED", "ERR_JWT_CLAIM_VALIDATION_FAILED", "ERR_JWS_SIGNATURE_VERIFICATION_FAILED"]) {
    await assert.rejects(
      verifyFirebaseToken("token", config, fetch, async () => {
        const error = new Error("Invalid Firebase token");
        error.code = code;
        throw error;
      }),
      (error) => error instanceof FirebaseAuthError,
      `Expected ${code} to remain an authentication failure`,
    );
  }
});


test("chat diagnostics log safe per-request metadata without secrets, identity or message text", async () => {
  const originalInfo = console.info;
  const originalError = console.error;
  const records = [];
  console.info = (...args) => records.push(args);
  console.error = (...args) => records.push(args);
  try {
    const { worker } = harness();
    const response = await worker.fetch(request("/api/chat", {
      headers: { authorization: "Bearer valid-token" },
      body: { message: "PRIVATE TEST MESSAGE", language: "ar" },
    }), { ...env, GEMINI_MODEL: "gemini-test-model" });
    assert.equal(response.status, 200);
    const logText = JSON.stringify(records);
    assert.match(logText, /sirsir_chat_request_completed/);
    assert.match(logText, /"stage":"gemini"/);
    assert.match(logText, /"outcome":"success"/);
    assert.match(logText, /"httpStatus":200/);
    assert.match(logText, /"language":"ar"/);
    assert.match(logText, /"model":"gemini-test-model"/);
    assert.match(logText, /"durationMs":/);
    assert.doesNotMatch(logText, /PRIVATE TEST MESSAGE|valid-token|firebase-user-1|test-gemini-key|test-web-api-key/);
  } finally {
    console.info = originalInfo;
    console.error = originalError;
  }
});

test("Gemini provider diagnostics include provider status/code but never provider response text", async () => {
  const originalInfo = console.info;
  const originalError = console.error;
  const records = [];
  console.info = (...args) => records.push(args);
  console.error = (...args) => records.push(args);
  try {
    const worker = createWorker({
      verifyFirebaseToken: async () => ({ uid: "sensitive-user-id" }),
      generateGeminiReply: async () => {
        throw new GeminiProviderError({ httpStatus: 429, providerStatus: "RESOURCE_EXHAUSTED", providerCode: 429 });
      },
    });
    const response = await worker.fetch(request("/api/chat", {
      headers: { authorization: "Bearer valid-token" },
      body: { message: "Do not log this text", language: "en" },
    }), { ...env, GEMINI_MODEL: "gemini-test-model" });
    assert.equal(response.status, 502);
    const logText = JSON.stringify(records);
    assert.match(logText, /"stage":"gemini"/);
    assert.match(logText, /"failureEvent":"gemini_provider_rejected_request"/);
    assert.match(logText, /"providerHttpStatus":429/);
    assert.match(logText, /"providerStatus":"RESOURCE_EXHAUSTED"/);
    assert.match(logText, /"providerCode":429/);
    assert.doesNotMatch(logText, /Do not log this text|sensitive-user-id|valid-token|test-gemini-key/);
  } finally {
    console.info = originalInfo;
    console.error = originalError;
  }
});


test("Gemini model resolver reports the actual default and preserves configured overrides", () => {
  assert.equal(getGeminiModel({}), "gemini-3.8-flash");
  assert.equal(getGeminiModel({ GEMINI_MODEL: "gemini-custom-model" }), "gemini-custom-model");
});

test("Gemini empty candidate responses use a distinct producer error", async () => {
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env: { GEMINI_API_KEY: "test-gemini-key" },
      fetchImpl: async () => new Response(JSON.stringify({ candidates: [] }), { status: 200 }),
    }),
    (error) => error instanceof GeminiEmptyResponseError,
  );
});

test("worker classifies producer empty-response errors without changing the HTTP contract", async () => {
  const originalInfo = console.info;
  const originalError = console.error;
  const records = [];
  console.info = (...args) => records.push(args);
  console.error = (...args) => records.push(args);
  try {
    const worker = createWorker({
      verifyFirebaseToken: async () => ({ uid: "firebase-user-1" }),
      generateGeminiReply: async () => { throw new GeminiEmptyResponseError(); },
    });
    const response = await worker.fetch(request("/api/chat", {
      headers: { authorization: "Bearer valid-token" },
      body: { message: "Hello", language: "en" },
    }), env);
    assert.equal(response.status, 502);
    assert.equal((await response.json()).error, "upstream_invalid_response");
    const logText = JSON.stringify(records);
    assert.match(logText, /"failureEvent":"gemini_empty_response"/);
    assert.doesNotMatch(logText, /firebase-user-1|valid-token|test-gemini-key|Hello/);
  } finally {
    console.info = originalInfo;
    console.error = originalError;
  }
});

test("diagnostics record the resolved default Gemini model when no override is configured", async () => {
  const originalInfo = console.info;
  const originalError = console.error;
  const records = [];
  console.info = (...args) => records.push(args);
  console.error = (...args) => records.push(args);
  try {
    const { worker } = harness();
    const response = await worker.fetch(request("/api/chat", {
      headers: { authorization: "Bearer valid-token" },
      body: { message: "Private", language: "en" },
    }), env);
    assert.equal(response.status, 200);
    assert.match(JSON.stringify(records), /"model":"gemini-3.8-flash"/);
  } finally {
    console.info = originalInfo;
    console.error = originalError;
  }
});
