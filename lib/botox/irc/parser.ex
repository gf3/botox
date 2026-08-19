defmodule Botox.Irc.Parser do
  @moduledoc """
  RFC 1459 message parser.
  """
  import NimbleParsec

  defp valid_octet?(rest, [n] = args, context, _line, _offset) when n >= 0 and n < 255,
    do: {rest, args, context}

  defp valid_octet?(_rest, [n], _context, _line, _offset), do: {:error, "Invalid IP octet #{n}"}

  defp to_tag(rest, [value, key], context, _line, _offset), do: {rest, [{key, value}], context}
  defp to_tag(rest, [key], context, _line, _offset), do: {rest, [{key, nil}], context}
  defp to_tag(_rest, val, _context, _line, _offset), do: {:error, "Invalid tag #{inspect(val)}"}

  defp unescape(rest, [value], context, _line, _offset) do
    {rest,
     [
       value
       |> String.replace(~r/\\$/, "")
       |> String.replace(~r/\\([^:srn\\])/, "\\1")
       |> String.replace("\\:", ";")
       |> String.replace("\\s", " ")
       |> String.replace("\\r", "\r")
       |> String.replace("\\n", "\n")
       |> String.replace("\\\\", "\\")
     ], context}
  end

  letter = utf8_string([?a..?z, ?A..?Z], 1)

  @specials [
    string("_"),
    string("|"),
    string("["),
    string("]"),
    string("\\"),
    string("`"),
    string("^"),
    string("{"),
    string("}")
  ]

  defparsecp(
    :nick,
    utf8_string(
      [{:not, 0}, {:not, 10}, {:not, 13}, {:not, 32}, {:not, 33}, {:not, 35}, {:not, 64}],
      min: 1
    )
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

  defparsecp(:octet, integer(min: 1, max: 3) |> post_traverse(:valid_octet?))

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

  defparsecp(
    :hostname,
    utf8_string([?a..?z, ?A..?Z, ?0..?9], min: 1)
    |> optional(utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1))
    |> repeat(concat(string("."), utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1)))
    |> lookahead_not(choice([string("!"), string("@"), string("/")] ++ @specials))
    |> reduce({Enum, :join, []})
  )

  defparsecp(
    :vendor,
    utf8_string([?a..?z, ?A..?Z, ?0..?9], min: 1)
    |> optional(utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1))
    |> repeat(concat(string("."), utf8_string([?a..?z, ?A..?Z, ?0..?9, 45, 46], min: 1)))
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

  defparsecp(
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

  defparsecp(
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

  defparsecp(
    :source,
    choice([
      parsec(:host),
      parsec(:nick)
      |> optional(concat(ignore(string("!")), parsec(:user)))
      |> optional(concat(ignore(string("@")), parsec(:host)))
    ])
    |> tag(:source)
  )

  defparsecp(
    :escaped_value,
    utf8_string([{:not, 0}, {:not, 10}, {:not, 13}, {:not, 32}, {:not, 59}], min: 1)
    |> optional()
    |> post_traverse({:unescape, []})
  )

  defparsecp(:key_name, ascii_string([?a..?z, ?A..?Z, ?0..?9, ?-], min: 1))

  defparsecp(
    :key,
    optional(ignore(string("+")))
    |> optional(parsec(:vendor) |> string("/"))
    |> parsec(:key_name)
    |> reduce({Enum, :join, []})
  )

  defparsecp(
    :tag,
    concat(
      parsec(:key),
      optional(ignore(string("=")) |> parsec(:escaped_value))
    )
    |> post_traverse({:to_tag, []})
  )

  defparsecp(
    :tags,
    concat(
      parsec(:tag),
      repeat(ignore(string(";")) |> parsec(:tag))
    )
    |> tag(:tags)
  )

  defparsecp(
    :message_tag,
    ignore(string("@"))
    |> parsec(:tags)
    |> ignore(parsec(:space))
  )

  defparsecp(
    :message,
    optional(ignore(string(":")) |> parsec(:source) |> ignore(parsec(:space)))
    |> parsec(:command)
    |> parsec(:params)
  )

  defparsec(
    :msg,
    choice([
      concat(parsec(:message_tag), parsec(:message)),
      parsec(:message_tag),
      parsec(:message)
    ])
    |> ignore(parsec(:crlf))
    |> eos()
  )
end
