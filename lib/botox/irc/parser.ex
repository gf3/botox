defmodule Botox.Irc.Parser do
  @moduledoc """
  RFC 1459 message parser.
  """
  import NimbleParsec

  def valid_octet?(rest, [n] = args, context, _line, _offset) when n >= 0 and n < 255,
    do: {rest, args, context}

  def valid_octet?(_rest, [n], _context, _line, _offset), do: {:error, "Invalid IP octet #{n}"}

  letter = utf8_string([?a..?z, ?A..?Z], 1)
  number = utf8_string([?0..?9], 1)

  @specials [
    string("|"),
    string("["),
    string("]"),
    string("\\"),
    string("`"),
    string("^"),
    string("{"),
    string("}")
  ]

  defparsec(
    :nick,
    letter
    |> repeat(choice([letter, number, string("-")] ++ @specials))
    |> reduce({Enum, :join, []})
    |> unwrap_and_tag(:nick)
  )

  defparsecp(:space, concat(string(" "), repeat(string(" "))))

  defparsecp(:crlf, concat(utf8_char([13]), utf8_char([10])))

  ch_string = utf8_string([{:not, 0}, {:not, 7}, {:not, 10}, {:not, 13}, {:not, 32}], min: 1)

  channel =
    concat(
      ignore(choice([string("#"), string("&")])),
      ch_string
    )

  mask =
    concat(
      ignore(choice([string("#"), string("$")])),
      ch_string
    )

  defparsecp(
    :user,
    utf8_string([{:not, 0}, {:not, 10}, {:not, 13}, {:not, 32}, {:not, 64}], min: 1)
    |> unwrap_and_tag(:user)
  )

  defparsec(:octet, integer(min: 1, max: 3) |> post_traverse(:valid_octet?))

  defparsecp(
    :cloak,
    utf8_string([?a..?z, ?A..?Z, ?0..?9], min: 1)
    |> optional(utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1))
    |> repeat(concat(string("/"), utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1)))
    |> lookahead_not(choice([string("!"), string("@"), string(".")] ++ @specials))
    |> reduce({Enum, :join, []})
  )

  defparsecp(
    :ip,
    parsec(:octet)
    |> ignore(string("."))
    |> parsec(:octet)
    |> ignore(string("."))
    |> parsec(:octet)
    |> ignore(string("."))
    |> parsec(:octet)
    |> reduce({List, :to_tuple, []})
  )

  defparsec(
    :hostname,
    utf8_string([?a..?z, ?A..?Z, ?0..?9], min: 1)
    |> optional(utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1))
    |> repeat(concat(string("."), utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1)))
    |> lookahead_not(choice([string("!"), string("@"), string("/")] ++ @specials))
    |> reduce({Enum, :join, []})
  )

  defparsecp(
    :host,
    choice([
      parsec(:ip),
      parsec(:hostname),
      parsec(:cloak)
    ])
    |> unwrap_and_tag(:host)
  )

  to =
    choice([
      channel,
      parsec(:user) |> ignore(string("@")) |> parsec(:host),
      parsec(:nick),
      mask
    ])

  defparsec(
    :target,
    concat(to, repeat(ignore(string(",")) |> parsec(:target)))
  )

  defparsecp(
    :trailing,
    utf8_string([{:not, 0}, {:not, 10}, {:not, 13}], min: 1)
  )

  defparsecp(
    :middle,
    utf8_string([{:not, 0}, {:not, 10}, {:not, 13}, {:not, 32}, {:not, 58}], 1)
    |> repeat(utf8_string([{:not, 0}, {:not, 10}, {:not, 13}, {:not, 32}], 1))
    |> reduce({Enum, :join, []})
  )

  defparsec(
    :params,
    concat(
      repeat(ignore(parsec(:space)) |> parsec(:middle)),
      optional(ignore(parsec(:space)) |> ignore(string(":")) |> parsec(:trailing))
    )
    |> tag(:params)
  )

  defparsecp(
    :command,
    choice([
      integer(3),
      concat(letter, repeat(letter)) |> reduce({Enum, :join, []})
    ])
    |> unwrap_and_tag(:command)
  )

  defparsec(
    :prefix,
    choice([
      parsec(:host),
      parsec(:nick)
      |> optional(concat(ignore(string("!")), parsec(:user)))
      |> optional(concat(ignore(string("@")), parsec(:host)))
    ])
  )

  defparsec(
    :msg,
    optional(ignore(string(":")) |> parsec(:prefix) |> ignore(parsec(:space)))
    |> parsec(:command)
    |> parsec(:params)
    |> ignore(parsec(:crlf))
    |> tag(:msg)
  )

  defparsec(:parse, repeat(parsec(:msg)))
end
