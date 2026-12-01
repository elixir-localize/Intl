defmodule Intl.RelativeTimeFormat do
  @moduledoc """
  Locale-sensitive relative time formatting, modelled on
  [`Intl.RelativeTimeFormat`](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Intl/RelativeTimeFormat).

  Produces strings such as "3 days ago", "in 2 hours", "yesterday",
  or "tomorrow" depending on the value, unit, and locale.

  Delegates to `Localize.DateTime.Relative` for the underlying
  formatting.

  """

  import Intl.Helpers, only: [is_keyword_list: 1]

  @style_to_format %{
    long: :standard,
    short: :short,
    narrow: :narrow
  }

  @doc """
  Formats a relative time value.

  ### Arguments

  * `value` is an integer representing the offset. Negative values
    indicate the past (for example, -1 for "1 day ago"), positive
    values indicate the future (for example, 2 for "in 2 hours").

  * `unit` is the time unit atom: `:second`, `:minute`, `:hour`,
    `:day`, `:week`, `:month`, `:year`, or `:quarter`.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is a locale identifier string or atom. The default
    is the current process locale.

  * `:style` is `:long`, `:short`, or `:narrow`. The default
    is `:long`.

  * `:numeric` is `:always` or `:auto`. When `:auto`, special
    forms like "yesterday" and "tomorrow" are used where the
    locale defines them. When `:always`, numeric forms like
    "1 day ago" and "in 1 day" are always used. The default
    is `:auto`.

  ### Returns

  * `{:ok, formatted_string}` on success.

  * `{:error, reason}` if the value, unit, or options are invalid.

  ### Examples

      iex> Intl.RelativeTimeFormat.format(-1, :day, locale: :en)
      {:ok, "yesterday"}

      iex> Intl.RelativeTimeFormat.format(2, :hour, locale: :en)
      {:ok, "in 2 hours"}

      iex> Intl.RelativeTimeFormat.format(-3, :day, locale: :en)
      {:ok, "3 days ago"}

      iex> Intl.RelativeTimeFormat.format(-1, :day, locale: :en, numeric: :always)
      {:ok, "1 day ago"}

  """
  @spec format(integer(), atom(), Keyword.t()) ::
          {:ok, String.t()} | {:error, term()}
  def format(value, unit, options \\ [])

  def format(value, unit, options) when is_keyword_list(options) do
    {style, options} = Keyword.pop(options, :style, :long)

    localize_format = Map.get(@style_to_format, style, :standard)

    localize_options =
      options
      |> Keyword.put(:unit, unit)
      |> Keyword.put(:format, localize_format)

    Localize.DateTime.Relative.to_string(value, localize_options)
  end

  def format(_value, _unit, options) do
    {:error, Intl.Helpers.invalid_options(options)}
  end

  @doc """
  Formats a relative time value into typed parts.

  Modelled on the JS `Intl.RelativeTimeFormat.formatToParts()`.
  Named forms ("yesterday") are a single `:literal` part; numeric
  forms tag the number as an `:integer` part carrying a `:unit`
  key, with the surrounding pattern text as `:literal` parts.

  ### Arguments

  * `value` is an integer offset.

  * `unit` is the time unit atom.

  * `options` is a keyword list of options. Accepts the same
    options as `format/3`.

  ### Options

  * The same options as `format/3`.

  ### Returns

  * `{:ok, parts}` where `parts` is a list of
    `%{type: atom, value: String.t()}` maps; `:integer` parts
    also carry a `:unit` key.

  * `{:error, reason}` if the value, unit, or options are invalid.

  ### Examples

      iex> Intl.RelativeTimeFormat.format_to_parts(-1, :day, locale: :en)
      {:ok, [%{type: :literal, value: "yesterday"}]}

      iex> Intl.RelativeTimeFormat.format_to_parts(-3, :day, locale: :en)
      {:ok, [
        %{type: :integer, value: "3", unit: :day},
        %{type: :literal, value: " days ago"}
      ]}

  """
  @spec format_to_parts(integer(), atom(), Keyword.t()) ::
          {:ok, [%{type: atom(), value: String.t()}]} | {:error, term()}
  def format_to_parts(value, unit, options \\ [])

  def format_to_parts(value, unit, options) when is_keyword_list(options) do
    {style, options} = Keyword.pop(options, :style, :long)

    localize_format = Map.get(@style_to_format, style, :standard)

    localize_options =
      options
      |> Keyword.put(:unit, unit)
      |> Keyword.put(:format, localize_format)

    Localize.DateTime.Relative.to_parts(value, localize_options)
  end

  def format_to_parts(_value, _unit, options) do
    {:error, Intl.Helpers.invalid_options(options)}
  end

  @doc """
  Formats a relative time value into typed parts, raising on error.

  Same as `format_to_parts/3` but returns the parts directly or raises.

  ### Arguments

  * `value` is an integer offset.

  * `unit` is the time unit atom.

  * `options` is a keyword list of options.

  ### Options

  * The same options as `format_to_parts/3`.

  ### Returns

  * A list of `%{type: atom, value: String.t()}` maps.

  ### Examples

      iex> Intl.RelativeTimeFormat.format_to_parts!(-1, :day, locale: :en)
      [%{type: :literal, value: "yesterday"}]

  """
  @spec format_to_parts!(integer(), atom(), Keyword.t()) ::
          [%{type: atom(), value: String.t()}] | no_return()
  def format_to_parts!(value, unit, options \\ []) do
    case format_to_parts(value, unit, options) do
      {:ok, parts} -> parts
      {:error, exception} -> raise exception
    end
  end

  @doc """
  Formats a relative time value, raising on error.

  Same as `format/3` but returns the string directly or raises.

  ### Arguments

  * `value` is an integer offset.

  * `unit` is the time unit atom.

  * `options` is a keyword list of options.

  ### Options

  * The same options as `format/3`.

  ### Returns

  * A formatted string.

  ### Examples

      iex> Intl.RelativeTimeFormat.format!(-1, :day, locale: :en)
      "yesterday"

  """
  @spec format!(integer(), atom(), Keyword.t()) :: String.t() | no_return()
  def format!(value, unit, options \\ []) do
    case format(value, unit, options) do
      {:ok, string} -> string
      {:error, exception} -> raise exception
    end
  end
end
