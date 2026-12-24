// The bug report relay: a small Cloudflare Worker between the game and Rob's Discord channel.
// The game's code is public, so the channel's webhook link lives only here, as the secret
// DISCORD_WEBHOOK. Setup and upkeep: README.md beside this file.
//
// Nothing about the sender is kept or passed on. Their address is used for one thing, the
// short-lived count that stops a flood, and is never written down.

const SUBJECT_MAX = 120;
const TEXT_MAX = 4000; // Discord holds 4096
const BODY_MAX = 32000;

export default {
  async fetch(request, env) {
    if (request.method !== "POST" || new URL(request.url).pathname !== "/report") {
      return new Response("Not found", { status: 404 });
    }
    const from = request.headers.get("CF-Connecting-IP") || "unknown";
    if (!(await env.PER_SENDER.limit({ key: from })).success || !(await env.EVERYONE.limit({ key: "all" })).success) {
      return new Response("Too many reports", { status: 429 });
    }
    if (Number(request.headers.get("Content-Length") || BODY_MAX + 1) > BODY_MAX) {
      return new Response("Too long", { status: 413 });
    }
    let report;
    try {
      report = await request.json();
    } catch {
      return new Response("Not a report", { status: 400 });
    }
    const text = clean(report?.text, TEXT_MAX);
    if (text === "") {
      return new Response("Not a report", { status: 400 });
    }
    if (!env.DISCORD_WEBHOOK) {
      return new Response("Not set up yet", { status: 503 });
    }
    const sent = await fetch(env.DISCORD_WEBHOOK, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(message(report, text)),
    }).catch(() => null);
    return sent?.ok ? new Response("Sent") : new Response("Discord did not take it", { status: 502 });
  },
};

export function message(report, text) {
  const facts = [["Version", report.version], ["Keeper Level", report.level], ["Graphics card", report.graphics]];
  return {
    username: "Clockwork Orchard bug reports",
    allowed_mentions: { parse: [] }, // a report can't ping anyone
    embeds: [{
      title: clean(report.subject, SUBJECT_MAX) || "(No subject)",
      description: text,
      color: 0xc9a14a,
      fields: facts.map(([name, value]) => ({ name, value: clean(value, 100) || "Unknown", inline: true })),
    }],
  };
}

// Plain, trimmed text of a safe length. Words can't be dressed up as a link to somewhere else.
export function clean(value, longest) {
  if (typeof value !== "string" && typeof value !== "number") return "";
  return String(value).replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, "").replaceAll("](", "] (").trim().slice(0, longest);
}
