// Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
//
// Run: BOT_TOKEN=123:abc dotnet run bot.cs   (.NET 10+, no project file and no packages needed)
using System.Text;
using System.Text.Json.Nodes;

var token = Environment.GetEnvironmentVariable("BOT_TOKEN") // from @BotFather; never write it into the code
    ?? throw new Exception("Set BOT_TOKEN first");
var api = Environment.GetEnvironmentVariable("TELEGRAM_API") ?? "https://api.telegram.org"; // change only for your own Bot API server
string[] emojis = ["👍", "❤", "🔥"]; // one of these, picked at random, per post

var http = new HttpClient { Timeout = TimeSpan.FromSeconds(60) };

async Task<JsonNode?> Call(string method, JsonObject parameters)
{
    var body = new StringContent(parameters.ToJsonString(), Encoding.UTF8, "application/json");
    var response = await http.PostAsync($"{api}/bot{token}/{method}", body);
    var answer = JsonNode.Parse(await response.Content.ReadAsStringAsync())!;
    if (answer["ok"]?.GetValue<bool>() != true) throw new Exception(answer["description"]?.ToString());
    return answer["result"];
}

Task React(JsonNode post, string emoji) => Call("setMessageReaction", new JsonObject
{
    ["chat_id"] = post["chat"]!["id"]!.GetValue<long>(),
    ["message_id"] = post["message_id"]!.GetValue<int>(),
    ["reaction"] = new JsonArray(new JsonObject { ["type"] = "emoji", ["emoji"] = emoji }),
});

var offset = 0;
while (true)
{
    JsonArray updates;
    try
    {
        // Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
        updates = (await Call("getUpdates", new JsonObject
        {
            ["offset"] = offset,
            ["timeout"] = 50,
            ["allowed_updates"] = new JsonArray("channel_post"),
        }))!.AsArray();
    }
    catch (Exception error)
    {
        Console.Error.WriteLine($"getUpdates failed: {error.Message}");
        await Task.Delay(5000);
        continue;
    }
    foreach (var update in updates)
    {
        offset = update!["update_id"]!.GetValue<int>() + 1;
        var post = update["channel_post"];
        if (post is null) continue;
        try
        {
            await React(post, emojis[Random.Shared.Next(emojis.Length)]);
        }
        catch
        {
            // A channel may allow only some reactions; the thumb is the one most keep.
            try { await React(post, "👍"); }
            catch (Exception error) { Console.Error.WriteLine($"reaction failed: {error.Message}"); }
        }
    }
}
