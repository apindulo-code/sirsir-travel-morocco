import test from "node:test";
import assert from "node:assert/strict";
import { generateGeminiReply, GeminiProviderError } from "../src/gemini.js";

const env = {
  GEMINI_API_KEY: "test-secret-never-log",
  GEMINI_MODEL: "gemini-3.8-flash",
  GEMINI_TIMEOUT_MS: "30000",
};

test("Gemini request uses configured model and returns generated text", async () => {
  let requestUrl;
  const reply = await generateGeminiReply({
    message: "Where is Tetouan?",
    language: "en",
    env,
    fetchImpl: async (url, options) => {
      requestUrl = new URL(url);
      assert.equal(options.method, "POST");
      assert.equal(options.headers["x-goog-api-key"], env.GEMINI_API_KEY);
      return new Response(JSON.stringify({
        candidates: [{ content: { parts: [{ text: "Tetouan is in northern Morocco." }] } }],
      }), { status: 200 });
    },
  });

  assert.equal(requestUrl.pathname, "/v1beta/models/gemini-3.8-flash:generateContent");
  assert.equal(reply, "Tetouan is in northern Morocco.");
});

test("Gemini retries a transient 503 and succeeds on the next attempt", async () => {
  let attempts = 0;
  const reply = await generateGeminiReply({
    message: "Hello",
    language: "en",
    env,
    fetchImpl: async () => {
      attempts += 1;
      if (attempts === 1) return new Response("temporarily unavailable", { status: 503 });
      return new Response(JSON.stringify({
        candidates: [{ content: { parts: [{ text: "Hello from SirSir." }] } }],
      }), { status: 200 });
    },
  });

  assert.equal(attempts, 2);
  assert.equal(reply, "Hello from SirSir.");
});

test("Gemini stops after three attempts when transient 503 persists", async () => {
  let attempts = 0;
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env,
      fetchImpl: async () => {
        attempts += 1;
        return new Response(JSON.stringify({
          error: { code: 503, status: "UNAVAILABLE", message: "Private provider detail" },
        }), { status: 503 });
      },
    }),
    (error) => error instanceof GeminiProviderError &&
      error.httpStatus === 503 &&
      error.providerStatus === "UNAVAILABLE" &&
      error.providerCode === 503 &&
      error.message === "Gemini provider request failed",
  );
  assert.equal(attempts, 3);
});

for (const [httpStatus, providerStatus] of [
  [400, "INVALID_ARGUMENT"],
  [403, "PERMISSION_DENIED"],
  [404, "NOT_FOUND"],
  [429, "RESOURCE_EXHAUSTED"],
]) {
  test(`Gemini ${httpStatus} response is not retried and becomes a safe typed provider error`, async () => {
    let attempts = 0;
    await assert.rejects(
      generateGeminiReply({
        message: "Hello",
        language: "en",
        env,
        fetchImpl: async () => {
          attempts += 1;
          return new Response(JSON.stringify({
            error: {
              code: httpStatus,
              status: providerStatus,
              message: "Sensitive provider detail must not be copied to logs",
            },
          }), { status: httpStatus });
        },
      }),
      (error) => {
        assert.ok(error instanceof GeminiProviderError);
        assert.equal(error.httpStatus, httpStatus);
        assert.equal(error.providerStatus, providerStatus);
        assert.equal(error.providerCode, httpStatus);
        assert.equal(error.message, "Gemini provider request failed");
        assert.equal(error.message.includes(env.GEMINI_API_KEY), false);
        return true;
      },
    );
    assert.equal(attempts, 1);
  });
}

test("Gemini retries a non-JSON transient response without exposing its body", async () => {
  let attempts = 0;
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env,
      fetchImpl: async () => {
        attempts += 1;
        return new Response("upstream failure", { status: 502 });
      },
    }),
    (error) => error instanceof GeminiProviderError &&
      error.httpStatus === 502 &&
      error.providerStatus === null &&
      error.providerCode === null,
  );
  assert.equal(attempts, 3);
});



for (const status of [500, 504]) {
  test(`Gemini retries transient HTTP ${status} and succeeds on the next attempt`, async () => {
    let attempts = 0;
    const reply = await generateGeminiReply({
      message: "مدينة تطوان أين تقع؟",
      language: "ar",
      env,
      fetchImpl: async () => {
        attempts += 1;
        if (attempts === 1) return new Response("temporary provider failure", { status });
        return new Response(JSON.stringify({
          candidates: [{ content: { parts: [{ text: "تقع تطوان شمال المغرب." }] } }],
        }), { status: 200 });
      },
    });
    assert.equal(attempts, 2);
    assert.equal(reply, "تقع تطوان شمال المغرب.");
  });
}

test("Gemini retries transient network TypeError but never retries AbortError or TimeoutError", async () => {
  let networkAttempts = 0;
  const reply = await generateGeminiReply({
    message: "Hello",
    language: "en",
    env,
    fetchImpl: async () => {
      networkAttempts += 1;
      if (networkAttempts === 1) throw new TypeError("simulated network failure");
      return new Response(JSON.stringify({
        candidates: [{ content: { parts: [{ text: "Recovered." }] } }],
      }), { status: 200 });
    },
  });
  assert.equal(networkAttempts, 2);
  assert.equal(reply, "Recovered.");

  for (const errorName of ["AbortError", "TimeoutError"]) {
    let attempts = 0;
    await assert.rejects(
      generateGeminiReply({
        message: "Hello",
        language: "en",
        env,
        fetchImpl: async () => {
          attempts += 1;
          const error = new Error("simulated cancellation");
          error.name = errorName;
          throw error;
        },
      }),
      (error) => error.name === "TimeoutError",
    );
    assert.equal(attempts, 1);
  }
});

test("Gemini does not retry when an attempt reaches its timeout", async () => {
  let attempts = 0;
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env: { ...env, GEMINI_TIMEOUT_MS: "2500" },
      fetchImpl: async (_url, options) => {
        attempts += 1;
        return new Promise((_resolve, reject) => {
          options.signal.addEventListener("abort", () => {
            const error = new Error("simulated abort");
            error.name = "AbortError";
            reject(error);
          }, { once: true });
        });
      },
    }),
    (error) => error.name === "TimeoutError",
  );
  assert.equal(attempts, 1);
});

test("Gemini stops before another attempt when backoff exceeds the remaining deadline", async () => {
  let attempts = 0;
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env,
      deadlineAt: Date.now() + 1500,
      fetchImpl: async () => {
        attempts += 1;
        return new Response("temporary", { status: 503 });
      },
    }),
    (error) => error.name === "TimeoutError",
  );
  assert.equal(attempts, 2);
});

test("Gemini honors a valid Retry-After value within the remaining deadline", async () => {
  let attempts = 0;
  const startedAt = Date.now();
  const reply = await generateGeminiReply({
    message: "Hello",
    language: "en",
    env,
    deadlineAt: Date.now() + 5000,
    fetchImpl: async () => {
      attempts += 1;
      if (attempts === 1) {
        return new Response("retry later", {
          status: 503,
          headers: { "retry-after": "1" },
        });
      }
      return new Response(JSON.stringify({
        candidates: [{ content: { parts: [{ text: "Retried." }] } }],
      }), { status: 200 });
    },
  });
  assert.equal(attempts, 2);
  assert.equal(reply, "Retried.");
  assert.ok(Date.now() - startedAt >= 900);
});

test("Gemini does not wait beyond its Retry-After cap", async () => {
  let attempts = 0;
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env,
      fetchImpl: async () => {
        attempts += 1;
        return new Response(JSON.stringify({
          error: { code: 503, status: "UNAVAILABLE" },
        }), {
          status: 503,
          headers: { "retry-after": "10" },
        });
      },
    }),
    (error) => error instanceof GeminiProviderError && error.httpStatus === 503,
  );
  assert.equal(attempts, 1);
});

test("Gemini missing secret fails before any network request", async () => {
  let called = false;
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env: {},
      fetchImpl: async () => { called = true; },
    }),
    /Gemini secret is not configured/,
  );
  assert.equal(called, false);
});
