// Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
//
// Run: BOT_TOKEN=123:abc dart run bot.dart   (Dart 3+, the language of Flutter; no packages needed)
import 'dart:convert';
import 'dart:io';
import 'dart:math';

final token = Platform
    .environment['BOT_TOKEN']; // from @BotFather; never write it into the code
final api =
    Platform.environment['TELEGRAM_API'] ??
    'https://api.telegram.org'; // change only for your own Bot API server
const emojis = ['👍', '❤', '🔥']; // one of these, picked at random, per post

final client = HttpClient();

Future<dynamic> call(String method, Map<String, dynamic> params) async {
  final request = await client.postUrl(Uri.parse('$api/bot$token/$method'));
  final body = utf8.encode(jsonEncode(params));
  request.headers.contentType = ContentType.json;
  request.contentLength = body.length;
  request.add(body);
  final response = await request.close().timeout(const Duration(seconds: 60));
  final answer = jsonDecode(await utf8.decodeStream(response));
  if (answer['ok'] != true) throw Exception(answer['description']);
  return answer['result'];
}

Future<void> react(Map<String, dynamic> post, String emoji) =>
    call('setMessageReaction', {
      'chat_id': post['chat']['id'],
      'message_id': post['message_id'],
      'reaction': [
        {'type': 'emoji', 'emoji': emoji},
      ],
    });

Future<void> main() async {
  if (token == null) {
    stderr.writeln('Set BOT_TOKEN first');
    exit(1);
  }
  final random = Random();
  var offset = 0;
  while (true) {
    List<dynamic> updates;
    try {
      // Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
      updates = await call('getUpdates', {
        'offset': offset,
        'timeout': 50,
        'allowed_updates': ['channel_post'],
      });
    } catch (error) {
      stderr.writeln('getUpdates failed: $error');
      await Future.delayed(const Duration(seconds: 5));
      continue;
    }
    for (final update in updates) {
      offset = update['update_id'] + 1;
      final post = update['channel_post'];
      if (post == null) continue;
      try {
        await react(post, emojis[random.nextInt(emojis.length)]);
      } catch (_) {
        try {
          await react(post, '👍'); // a channel may allow only some reactions; the thumb is the one most keep
        } catch (error) {
          stderr.writeln('reaction failed: $error');
        }
      }
    }
  }
}
