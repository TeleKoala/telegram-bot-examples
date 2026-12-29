# Moderation bot for groups: deletes links and the "joined" / "left" messages.
#
# Run: BOT_TOKEN=123:abc ruby bot.rb   (Ruby 3.0+, no gems needed)
# The bot must be an admin of the group with the right to delete messages.
require "json"
require "net/http"

# ---- Options -------------------------------------------------------------
DELETE_LINKS = true          # remove messages that contain a link
ADMINS_MAY_POST_LINKS = true # ...but leave the admins' links alone
DELETE_JOIN_MESSAGES = true  # remove "Anna joined the group"
DELETE_LEAVE_MESSAGES = true # remove "Anna left the group"
# --------------------------------------------------------------------------

TOKEN = ENV.fetch("BOT_TOKEN") # from @BotFather; never write it into the code
API = ENV.fetch("TELEGRAM_API", "https://api.telegram.org") # change only for your own Bot API server

def call(method, **params)
  uri = URI("#{API}/bot#{TOKEN}/#{method}")
  answer = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", read_timeout: 60) do |http|
    JSON.parse(http.post(uri.path, params.to_json, "Content-Type" => "application/json").body)
  end
  raise answer["description"].to_s unless answer["ok"]
  answer["result"]
end

# Telegram marks links itself: "url" is a typed address, "text_link" a link hidden behind words.
def link?(message)
  (message.fetch("entities", []) + message.fetch("caption_entities", [])).any? { |entity| %w[url text_link].include?(entity["type"]) }
end

def admin?(message)
  chat = message["chat"]
  # Posts of the linked channel and of anonymous admins come in the name of a chat, not of a person.
  return true if message["is_automatic_forward"] || message.dig("sender_chat", "id") == chat["id"]
  member = call("getChatMember", chat_id: chat["id"], user_id: message["from"]["id"])
  %w[creator administrator].include?(member["status"])
end

def unwanted?(message)
  return false unless %w[group supergroup].include?(message["chat"]["type"])
  return DELETE_JOIN_MESSAGES if message.key?("new_chat_members")
  return DELETE_LEAVE_MESSAGES if message.key?("left_chat_member")
  return !(ADMINS_MAY_POST_LINKS && admin?(message)) if DELETE_LINKS && link?(message)
  false
end

offset = 0
loop do
  # Long polling: Telegram answers as soon as there is a message, or after 50 seconds with nothing.
  # Edited messages are checked too, or a link could be added after the fact.
  updates = call("getUpdates", offset: offset, timeout: 50, allowed_updates: %w[message edited_message])
  updates.each do |update|
    offset = update["update_id"] + 1
    message = update["message"] || update["edited_message"] or next
    call("deleteMessage", chat_id: message["chat"]["id"], message_id: message["message_id"]) if unwanted?(message)
  rescue StandardError => error
    warn "could not delete: #{error.message}" # most often: the bot is not an admin
  end
rescue StandardError => error
  warn "getUpdates failed: #{error.message}"
  sleep 5
end
