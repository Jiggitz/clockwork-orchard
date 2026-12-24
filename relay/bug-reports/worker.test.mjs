// Run: node --test relay/bug-reports/worker.test.mjs
import assert from "node:assert/strict";
import { test } from "node:test";
import worker from "./worker.mjs";

const allow = { limit: async () => ({ success: true }) };
const refuse = { limit: async () => ({ success: false }) };
const good = { version: "Pre Release Beta 0.0.1.16", level: 7, graphics: "Test card", subject: "Apples", text: "They float." };

async function send(report, { env = {}, method = "POST", path = "/report", discord = 204 } = {}) {
  const posts = [];
  const real = globalThis.fetch;
  globalThis.fetch = async (url, init) => {
    posts.push({ url, body: JSON.parse(init.body) });
    if (discord === "down") throw new Error("down");
    return new Response(null, { status: discord });
  };
  const body = method === "GET" ? undefined : typeof report === "string" ? report : JSON.stringify(report);
  const headers = { "CF-Connecting-IP": "203.0.113.9", "Content-Length": String(new TextEncoder().encode(body ?? "").length) };
  try {
    const answer = await worker.fetch(new Request("https://relay.test" + path, { method, body, headers }),
      { PER_SENDER: allow, EVERYONE: allow, DISCORD_WEBHOOK: "https://discord.test/hook", ...env });
    return { status: answer.status, posts };
  } finally {
    globalThis.fetch = real;
  }
}

test("a report reaches Discord with its version, and nothing about the sender", async () => {
  const { status, posts } = await send(good);
  assert.equal(status, 200);
  assert.equal(posts[0].url, "https://discord.test/hook");
  const embed = posts[0].body.embeds[0];
  assert.equal(embed.title, "Apples");
  assert.equal(embed.description, "They float.");
  assert.deepEqual(embed.fields.map((f) => f.value), ["Pre Release Beta 0.0.1.16", "7", "Test card"]);
  assert.ok(!JSON.stringify(posts).includes("203.0.113.9"));
  assert.deepEqual(posts[0].body.allowed_mentions, { parse: [] });
});

test("a missing subject and missing facts still go through", async () => {
  const { status, posts } = await send({ text: "Help" });
  assert.equal(status, 200);
  assert.equal(posts[0].body.embeds[0].title, "(No subject)");
  assert.equal(posts[0].body.embeds[0].fields[0].value, "Unknown");
});

test("the longest report stays inside Discord's limits, and disguised links are broken", async () => {
  const { posts } = await send({ ...good, subject: "s".repeat(500), text: "[a](http://x) " + "](".repeat(6000) });
  const embed = posts[0].body.embeds[0];
  assert.ok(embed.title.length <= 256);
  assert.ok(!embed.description.includes("]("));
  assert.ok(embed.description.length <= 4096);
});

test("what is not a report is turned away without troubling Discord", async () => {
  for (const [report, options, want] of [
    ["not json", {}, 400], ["null", {}, 400], [{ ...good, text: "   " }, {}, 400], [{ ...good, text: { a: 1 } }, {}, 400],
    ["x".repeat(40000), {}, 413], [good, { method: "GET" }, 404], [good, { path: "/" }, 404],
    [good, { env: { PER_SENDER: refuse } }, 429], [good, { env: { EVERYONE: refuse } }, 429], [good, { env: { DISCORD_WEBHOOK: undefined } }, 503],
  ]) {
    const { status, posts } = await send(report, options);
    assert.equal(status, want);
    assert.equal(posts.length, 0);
  }
});

test("a report Discord did not take is never called sent", async () => {
  assert.equal((await send(good, { discord: 404 })).status, 502);
  assert.equal((await send(good, { discord: 429 })).status, 502);
  assert.equal((await send(good, { discord: "down" })).status, 502);
});
