// Moderation bot for groups: deletes links and the "joined" / "left" messages.
//
// Run: BOT_TOKEN=123:abc node bot.mjs   (Node.js 18+, no packages needed)
// The bot must be an admin of the group with the right to delete messages.

// ---- Options -------------------------------------------------------------
const DELETE_LINKS = true; //          remove messages that contain a link
const ADMINS_MAY_POST_LINKS = true; // ...but leave the admins' links alone
const DELETE_JOIN_MESSAGES = true; //  remove "Anna joined the group"
const DELETE_LEAVE_MESSAGES = true; // remove "Anna left the group"
// --------------------------------------------------------------------------

const TOKEN = process.env.BOT_TOKEN; // from @BotFather; never write it into the code
const API = process.env.TELEGRAM_API || "https://api.telegram.org"; // change only for your own Bot API server

if (!TOKEN) throw new Error("Set BOT_TOKEN first");

async function call(method, params) {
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

// Telegram marks links itself: "url" is a typed address, "text_link" a link hidden behind words.
const hasLink = (message) =>
  [...(message.entities ?? []), ...(message.caption_entities ?? [])].some((entity) =>
    ["url", "text_link"].includes(entity.type),
  );

async function isAdmin(message) {
  // Posts of the linked channel and of anonymous admins come in the name of a chat, not of a person.
  if (message.is_automatic_forward || message.sender_chat?.id === message.chat.id) return true;
  const member = await call("getChatMember", { chat_id: message.chat.id, user_id: message.from.id });
  return ["creator", "administrator"].includes(member.status);
}

async function unwanted(message) {
  if (!["group", "supergroup"].includes(message.chat.type)) return false;
  if (message.new_chat_members) return DELETE_JOIN_MESSAGES;
  if (message.left_chat_member) return DELETE_LEAVE_MESSAGES;
  if (DELETE_LINKS && hasLink(message)) return !(ADMINS_MAY_POST_LINKS && (await isAdmin(message)));
  return false;
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

let offset = 0;
while (true) {
  let updates;
  try {
    // Long polling: Telegram answers as soon as there is a message, or after 50 seconds with nothing.
    // Edited messages are checked too, or a link could be added after the fact.
    updates = await call("getUpdates", { offset, timeout: 50, allowed_updates: ["message", "edited_message"] });
  } catch (error) {
    console.error("getUpdates failed:", error.message);
    await sleep(5000);
    continue;
  }
  for (const update of updates) {
    offset = update.update_id + 1;
    const message = update.message ?? update.edited_message;
    try {
      if (message && (await unwanted(message))) {
        await call("deleteMessage", { chat_id: message.chat.id, message_id: message.message_id });
      }
    } catch (error) {
      console.error("could not delete:", error.message); // most often: the bot is not an admin
    }
  }
}
