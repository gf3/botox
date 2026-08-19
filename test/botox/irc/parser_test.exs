defmodule BotoxTest.Irc.ParserTest do
  use ExUnit.Case, async: true
  alias Botox.Irc.Parser

  @messages %{
    ":js-irc!n=js-irc@bas1-hamilton14-1177553042.dsl.bell.ca JOIN #runlevel6\r\n" => [
      nick: "js-irc",
      user: "n=js-irc",
      host: "bas1-hamilton14-1177553042.dsl.bell.ca",
      command: "JOIN",
      params: ["#runlevel6"]
    ],
    ":brown.freenode.net 353 js-irc = #runlevel6 :js-irc @gf3 @ChanServ \r\n" => [
      host: "brown.freenode.net",
      command: 353,
      params: ["js-irc", "=", "#runlevel6", "js-irc @gf3 @ChanServ "]
    ],
    ":ChanServ!ChanServ@services NOTICE js-irc :[#runlevel6] Welcome to #Runlevel6, updates available at http://wiki.runlevel6.org\r\n" =>
      [
        nick: "ChanServ",
        user: "ChanServ",
        host: "services",
        command: "NOTICE",
        params: [
          "js-irc",
          "[#runlevel6] Welcome to #Runlevel6, updates available at http://wiki.runlevel6.org"
        ]
      ],
    ":leguin.freenode.net 333 basic-irc-js-bot #nlogax basic-irc-js-bot!~irc-js@c-89-160-40-86.cust.bredband2.com 1332238371\r\n" =>
      [
        host: "leguin.freenode.net",
        command: 333,
        params: [
          "basic-irc-js-bot",
          "#nlogax",
          "basic-irc-js-bot!~irc-js@c-89-160-40-86.cust.bredband2.com",
          "1332238371"
        ]
      ],
    ":dfr|mac!dfr|work@nat/google/x-eltajcubwujzgfkk QUIT :Ping timeout: 240 seconds\r\n" => [
      nick: "dfr|mac",
      user: "dfr|work",
      host: "nat/google/x-eltajcubwujzgfkk",
      command: "QUIT",
      params: ["Ping timeout: 240 seconds"]
    ],
    ":nlogax!~nlogax@unaffiliated/nlogax KICK #nlogax ircjsbot :ircjsbot\r\n" => [
      nick: "nlogax",
      user: "~nlogax",
      host: "unaffiliated/nlogax",
      command: "KICK",
      params: ["#nlogax", "ircjsbot", "ircjsbot"]
    ],
    ":holmes.freenode.net 004 ircjsbot holmes.freenode.net ircd-seven-1.1.3 DOQRSZaghilopswz CFILMPQbcefgijklmnopqrstvz bkloveqjfI\r\n" =>
      [
        host: "holmes.freenode.net",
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
      host: "irc.example.com",
      command: "BATCH",
      params: ["+VUN2ot", "metadata"]
    ],
    "@batch=VUN2ot :irc.example.com 761 client user1 url * :http://www.example.com\r\n" => [
      tags: [{"VUN2ot", "batch"}],
      host: "irc.example.com",
      command: 761,
      params: ["client", "user1", "url", "*", "http://www.example.com"]
    ],
    "@batch=VUN2ot :irc.example.com 761 client user1 im.xmpp * :user1@xmpp.example.com\r\n" => [
      tags: [{"VUN2ot", "batch"}],
      host: "irc.example.com",
      command: 761,
      params: ["client", "user1", "im.xmpp", "*", "user1@xmpp.example.com"]
    ],
    "@batch=VUN2ot :irc.example.com 761 client user1 bot-likeliness-score visible-only-for-admin :42\r\n" =>
      [
        tags: [{"VUN2ot", "batch"}],
        host: "irc.example.com",
        command: 761,
        params: ["client", "user1", "bot-likeliness-score", "visible-only-for-admin", "42"]
      ],
    ":irc.example.com BATCH -VUN2ot\r\n" => [
      host: "irc.example.com",
      command: "BATCH",
      params: ["-VUN2ot"]
    ]
  }

  test "parses IRC messages correctly" do
    for {k, v} <- @messages, do: assert(parse(k) == v)
  end

  defp parse(msg) do
    case Parser.msg(msg) do
      {:ok, [msg: msg], _, _, _, _} -> msg
      {:ok, [tag: tag], _, _, _, _} -> tag
      err -> flunk("failed to parse msg: #{inspect(err)}")
    end
  end
end
