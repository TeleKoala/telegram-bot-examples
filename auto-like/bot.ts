// Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
//
// Run: BOT_TOKEN=123:abc deno run --allow-net --allow-env bot.ts
// No packages needed.

type Post = { message_id: number; chat: { id: number } };
type Update = { update_id: number; channel_post?: Post };

const TOKEN: string | undefined = process.env.BOT_TOKEN; // from @BotFather; never write it into the code
const API: string = process.env.TELEGRAM_API || "https://api.telegram.org"; // change only for your own Bot API server
const EMOJIS: string[] = ["👍", "❤", "🔥"]; // one of these, picked at random, per post

if (!TOKEN) throw new Error("Set BOT_TOKEN first");

async function call<T>(method: string, params: object): Promise<T> {
  const response = await fetch(`${API}/bot${TOKEN}/${method}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(params),
    signal: AbortSignal.timeout(60_000),
  });
  const answer = await response.json();
  if (!answer.ok) throw new Error(answer.description);
  return answer.result;
}

const react = (post: Post, emoji: string): Promise<boolean> =>
  call("setMessageReaction", {
    chat_id: post.chat.id,
    message_id: post.message_id,
    reaction: [{ type: "emoji", emoji }],
  });

const sleep = (ms: number): Promise<void> => new Promise((resolve) => setTimeout(resolve, ms));

let offset = 0;
while (true) {
  let updates: Update[];
  try {
    // Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
    updates = await call<Update[]>("getUpdates", { offset, timeout: 50, allowed_updates: ["channel_post"] });
  } catch (error) {
    console.error("getUpdates failed:", (error as Error).message);
    await sleep(5000);
    continue;
  }
  for (const update of updates) {
    offset = update.update_id + 1;
    const post = update.channel_post;
    if (!post) continue;
    try {
      await react(post, EMOJIS[Math.floor(Math.random() * EMOJIS.length)]);
    } catch {
      // A channel may allow only some reactions; the thumb is the one most keep.
      await react(post, "👍").catch((error: Error) => console.error("reaction failed:", error.message));
    }
  }
}
