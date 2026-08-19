defmodule BotoxTest.Irc.ParserTest do
  use ExUnit.Case, async: true
  alias Botox.Irc.Parser

  @messages %{
    ":js-irc!n=js-irc@bas1-hamilton14-1177553042.dsl.bell.ca JOIN #runlevel6\r\n" => [
      source: [
        nick: "js-irc",
        user: "n=js-irc",
        host: "bas1-hamilton14-1177553042.dsl.bell.ca"
      ],
      command: "JOIN",
      params: ["#runlevel6"]
    ],
    ":brown.freenode.net 353 js-irc = #runlevel6 :js-irc @gf3 @ChanServ \r\n" => [
      source: [host: "brown.freenode.net"],
      command: 353,
      params: ["js-irc", "=", "#runlevel6", "js-irc @gf3 @ChanServ "]
    ],
    ":ChanServ!ChanServ@services NOTICE js-irc :[#runlevel6] Welcome to #Runlevel6, updates available at http://wiki.runlevel6.org\r\n" =>
      [
        source: [
          nick: "ChanServ",
          user: "ChanServ",
          host: "services"
        ],
        command: "NOTICE",
        params: [
          "js-irc",
          "[#runlevel6] Welcome to #Runlevel6, updates available at http://wiki.runlevel6.org"
        ]
      ],
    ":leguin.freenode.net 333 basic-irc-js-bot #nlogax basic-irc-js-bot!~irc-js@c-89-160-40-86.cust.bredband2.com 1332238371\r\n" =>
      [
        source: [host: "leguin.freenode.net"],
        command: 333,
        params: [
          "basic-irc-js-bot",
          "#nlogax",
          "basic-irc-js-bot!~irc-js@c-89-160-40-86.cust.bredband2.com",
          "1332238371"
        ]
      ],
    ":dfr|mac!dfr|work@nat/google/x-eltajcubwujzgfkk QUIT :Ping timeout: 240 seconds\r\n" => [
      source: [
        nick: "dfr|mac",
        user: "dfr|work",
        host: "nat/google/x-eltajcubwujzgfkk"
      ],
      command: "QUIT",
      params: ["Ping timeout: 240 seconds"]
    ],
    ":nlogax!~nlogax@unaffiliated/nlogax KICK #nlogax ircjsbot :ircjsbot\r\n" => [
      source: [
        nick: "nlogax",
        user: "~nlogax",
        host: "unaffiliated/nlogax"
      ],
      command: "KICK",
      params: ["#nlogax", "ircjsbot", "ircjsbot"]
    ],
    ":holmes.freenode.net 004 ircjsbot holmes.freenode.net ircd-seven-1.1.3 DOQRSZaghilopswz CFILMPQbcefgijklmnopqrstvz bkloveqjfI\r\n" =>
      [
        source: [host: "holmes.freenode.net"],
        command: 4,
        params: [
          "ircjsbot",
          "holmes.freenode.net",
          "ircd-seven-1.1.3",
          "DOQRSZaghilopswz",
          "CFILMPQbcefgijklmnopqrstvz",
          "bkloveqjfI"
        ]
      ],
    ":irc.example.com BATCH +VUN2ot metadata\r\n" => [
      source: [host: "irc.example.com"],
      command: "BATCH",
      params: ["+VUN2ot", "metadata"]
    ],
    "@batch=VUN2ot :irc.example.com 761 client user1 url * :http://www.example.com\r\n" => [
      tags: [{"batch", "VUN2ot"}],
      source: [host: "irc.example.com"],
      command: 761,
      params: ["client", "user1", "url", "*", "http://www.example.com"]
    ],
    "@batch=VUN2ot :irc.example.com 761 client user1 im.xmpp * :user1@xmpp.example.com\r\n" => [
      tags: [{"batch", "VUN2ot"}],
      source: [host: "irc.example.com"],
      command: 761,
      params: ["client", "user1", "im.xmpp", "*", "user1@xmpp.example.com"]
    ],
    "@batch=VUN2ot :irc.example.com 761 client user1 bot-likeliness-score visible-only-for-admin :42\r\n" =>
      [
        tags: [{"batch", "VUN2ot"}],
        source: [host: "irc.example.com"],
        command: 761,
        params: ["client", "user1", "bot-likeliness-score", "visible-only-for-admin", "42"]
      ],
    ":irc.example.com BATCH -VUN2ot\r\n" => [
      source: [host: "irc.example.com"],
      command: "BATCH",
      params: ["-VUN2ot"]
    ],
    "@aaa=bbb;ccc;example.com/ddd=eee :nick!ident@host.com PRIVMSG me :Hello\r\n" => [
      tags: [{"aaa", "bbb"}, {"ccc", nil}, {"example.com/ddd", "eee"}],
      source: [
        nick: "nick",
        user: "ident",
        host: "host.com"
      ],
      command: "PRIVMSG",
      params: ["me", "Hello"]
    ],
    "@example-tag=example-value PRIVMSG #channel :Message\r\n" => [
      tags: [{"example-tag", "example-value"}],
      command: "PRIVMSG",
      params: ["#channel", "Message"]
    ],
    "@+example-client-tag=example-value PRIVMSG #channel :Message\r\n" => [
      tags: [{"example-client-tag", "example-value"}],
      command: "PRIVMSG",
      params: ["#channel", "Message"]
    ],
    "@+icon=https://example.com/favicon.png :url_bot!bot@example.com PRIVMSG #channel :Example.com: A News Story\r\n" =>
      [
        tags: [{"icon", "https://example.com/favicon.png"}],
        source: [
          nick: "url_bot",
          user: "bot",
          host: "example.com"
        ],
        command: "PRIVMSG",
        params: ["#channel", "Example.com: A News Story"]
      ],
    "@+example.com/foo=bar :irc.example.com NOTICE #channel :A vendor-prefixed client-only tagged message\r\n" =>
      [
        tags: [{"example.com/foo", "bar"}],
        source: [host: "irc.example.com"],
        command: "NOTICE",
        params: ["#channel", "A vendor-prefixed client-only tagged message"]
      ]
  }

  test "parses IRC messages correctly" do
    for {k, v} <- @messages, do: assert(parse(k) == v)
  end

  test "unescapes tag values" do
    assert [
             tags: [{"example", "raw+:=,escaped; \\"}],
             source: [host: "irc.example.com"],
             command: "NOTICE",
             params: ["#channel", "Message"]
           ] =
             parse(
               "@+example=raw+:=,escaped\\:\\s\\\\ :irc.example.com NOTICE #channel :Message\r\n"
             )
  end

  defp parse(msg) do
    case Parser.msg(msg) do
      {:ok, msg, _, _, _, _} -> msg
      err -> flunk("failed to parse msg: #{inspect(err)}")
    end
  end
end
