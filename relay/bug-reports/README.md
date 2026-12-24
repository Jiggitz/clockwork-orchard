# The bug report relay

A Cloudflare Worker named `orchard-bug-reports`, at `https://bugs.collagrafy.com/report`. The game sends a bug report here (game/scripts/bug_report.gd), and the relay posts it in Rob's private Discord channel.

It exists because this repository is public. A Discord webhook link in the game's code could be copied by anyone and used to fill the channel. **The link is only ever kept as the Worker's secret `DISCORD_WEBHOOK`. Never put it in this repository.**

- **Limits:** 3 reports a minute from one connection and 20 a minute in all, counted by the bindings `PER_SENDER` and `EVERYONE`. Cloudflare counts these separately in each of its locations.
- **Privacy:** the sender's address is used only for that count. The relay does not store it, log it or pass it on, and Worker logs are off.
- **To change the channel, or if the link leaks:** delete the webhook in Discord and make a new one. Then in Cloudflare open Workers & Pages, `orchard-bug-reports`, Settings, Variables and Secrets, and replace `DISCORD_WEBHOOK`.
- **To stop reports for a while:** delete the webhook in Discord. The game then tells players the report could not be delivered.
- **To change the relay:** edit worker.mjs, run `node --test relay/bug-reports/worker.test.mjs`, and upload it to the same Worker, keeping its secret and both limits. Games already installed use the address above, so it must keep working.
