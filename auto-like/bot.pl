#!/usr/bin/env perl
# Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
#
# Run: BOT_TOKEN=123:abc perl bot.pl   (Perl 5.14+; core modules, plus IO::Socket::SSL for https, which most systems have)
use strict;
use warnings;
use utf8;
use HTTP::Tiny;
use JSON::PP;

my $token  = $ENV{BOT_TOKEN} or die "Set BOT_TOKEN first\n";    # from @BotFather; never write it into the code
my $api    = $ENV{TELEGRAM_API} || 'https://api.telegram.org';  # change only for your own Bot API server
my @emojis = ('👍', '❤', '🔥');                                 # one of these, picked at random, per post

my $http = HTTP::Tiny->new(timeout => 60);
my $json = JSON::PP->new->utf8;

sub call {
    my ($method, $params) = @_;
    my $response = $http->post("$api/bot$token/$method",
        { headers => { 'Content-Type' => 'application/json' }, content => $json->encode($params) });
    my $answer = eval { $json->decode($response->{content}) };
    die(($answer ? $answer->{description} : $response->{reason}) . "\n") unless $answer && $answer->{ok};
    return $answer->{result};
}

sub react {
    my ($post, $emoji) = @_;
    call('setMessageReaction', {
        chat_id    => $post->{chat}{id},
        message_id => $post->{message_id},
        reaction   => [ { type => 'emoji', emoji => $emoji } ],
    });
}

my $offset = 0;
while (1) {
    # Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
    my $updates = eval { call('getUpdates', { offset => $offset, timeout => 50, allowed_updates => ['channel_post'] }) };
    if (!$updates) {
        warn "getUpdates failed: $@";
        sleep 5;
        next;
    }
    for my $update (@$updates) {
        $offset = $update->{update_id} + 1;
        my $post = $update->{channel_post} or next;
        next if eval { react($post, $emojis[ rand @emojis ]); 1 };
        # A channel may allow only some reactions; the thumb is the one most keep.
        eval { react($post, '👍'); 1 } or warn "reaction failed: $@";
    }
}
