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

for (const [httpStatus, providerStatus] of [
  [400, "INVALID_ARGUMENT"],
  [403, "PERMISSION_DENIED"],
  [404, "NOT_FOUND"],
  [429, "RESOURCE_EXHAUSTED"],
  [500, "INTERNAL"],
]) {
  test(`Gemini ${httpStatus} response becomes a safe typed provider error`, async () => {
    await assert.rejects(
      generateGeminiReply({
        message: "Hello",
        language: "en",
        env,
        fetchImpl: async () => new Response(JSON.stringify({
          error: {
            code: httpStatus,
            status: providerStatus,
            message: "Sensitive provider detail must not be copied to logs",
          },
        }), { status: httpStatus }),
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
  });
}

test("Gemini non-JSON error response remains safely classified", async () => {
  await assert.rejects(
    generateGeminiReply({
      message: "Hello",
      language: "en",
      env,
      fetchImpl: async () => new Response("upstream failure", { status: 502 }),
    }),
    (error) => error instanceof GeminiProviderError &&
      error.httpStatus === 502 &&
      error.providerStatus === null &&
      error.providerCode === null,
  );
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
