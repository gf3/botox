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
      ]
  }

  test "parses IRC messages correctly" do
    for {k, v} <- @messages, do: assert(parse(k) == v)
  end

  defp parse(msg) do
    case Parser.msg(msg) do
      {:ok, [msg: msg], _, _, _, _} -> msg
      err -> flunk("failed to parse msg: #{inspect(err)}")
    end
  end
end
