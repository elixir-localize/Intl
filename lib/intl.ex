defmodule Intl do
  @moduledoc """
  An Elixir interface to internationalization functions modelled on the
  [JavaScript Intl API](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Intl).

  This module delegates to the `Localize` library for locale-aware
  formatting and provides the top-level `Intl` static methods:
  `get_canonical_locales/1`, `supported_locales_of/1`, and
  `supported_values_of/1`.

  The sub-modules mirror the JS Intl constructors adapted to idiomatic
  Elixir: options are passed as keyword lists, return values use
  `{:ok, result}` / `{:error, reason}` tuples, and bang variants are
  provided for convenience.

  ## Sub-modules

  * `Intl.NumberFormat` — locale-aware number, currency, percent, and unit formatting.

  * `Intl.DateTimeFormat` — locale-aware date and time formatting.

  * `Intl.ListFormat` — locale-aware list joining with conjunctions, disjunctions, or units.

  * `Intl.DisplayNames` — localized display names for regions, languages, and currencies.

  * `Intl.RelativeTimeFormat` — relative time strings such as "3 days ago" or "in 2 hours".

  * `Intl.PluralRules` — plural category selection (zero, one, two, few, many, other).

  * `Intl.Collator` — locale-aware string comparison and sorting.

  * `Intl.DurationFormat` — locale-aware duration formatting.

  * `Intl.Segmenter` — text segmentation into graphemes, words, or sentences.

  """

  @doc """
  Returns canonical locale name strings for the given locale identifiers.

  Parses and canonicalizes each locale string according to BCP 47 /
  RFC 5646 rules.

  ### Arguments

  * `locales` is a locale identifier string or a list of locale
    identifier strings.

  ### Returns

  * `{:ok, list}` where `list` is a list of canonical locale name
    strings.

  * `{:error, exception}` if any locale identifier cannot be parsed,
    or `locales` is neither a locale identifier nor a list.

  ### Examples

      iex> Intl.get_canonical_locales("en-us")
      {:ok, ["en-US"]}

      iex> Intl.get_canonical_locales(["en-us", "fr-FR"])
      {:ok, ["en-US", "fr-FR"]}

  """
  @spec get_canonical_locales(String.t() | [String.t()]) ::
          {:ok, [String.t()]} | {:error, term()}
  def get_canonical_locales(locales) when is_binary(locales) do
    get_canonical_locales([locales])
  end

  def get_canonical_locales(locales) when is_list(locales) do
    results = Enum.reduce_while(locales, [], &accumulate_canonical_locale/2)

    case results do
      {:error, _reason} = error -> error
      list when is_list(list) -> {:ok, Enum.reverse(list)}
    end
  end

  def get_canonical_locales(locales) do
    {:error, Intl.Helpers.invalid_value(locales, "a locale identifier or a list of them")}
  end

  defp accumulate_canonical_locale(locale, accumulator) do
    case canonical_locale(locale) do
      {:ok, canonical} -> {:cont, [canonical | accumulator]}
      {:error, _reason} = error -> {:halt, error}
    end
  end

  defp canonical_locale(locale) do
    with {:ok, tag} <- Localize.LanguageTag.parse(locale),
         {:ok, canonical} <- Localize.LanguageTag.canonicalize(tag) do
      {:ok, Localize.LanguageTag.to_string(canonical)}
    end
  end

  @doc """
  Returns canonical locale name strings, raising on error.

  Same as `get_canonical_locales/1` but returns the list directly
  or raises an exception.

  ### Arguments

  * `locales` is a locale identifier string or a list of locale
    identifier strings.

  ### Returns

  * A list of canonical locale name strings.

  ### Examples

      iex> Intl.get_canonical_locales!("en-us")
      ["en-US"]

  """
  @spec get_canonical_locales!(String.t() | [String.t()]) :: [String.t()] | no_return()
  def get_canonical_locales!(locales) do
    case get_canonical_locales(locales) do
      {:ok, list} -> list
      {:error, exception} -> raise exception
    end
  end

  @doc """
  Returns the subset of the given locales that are supported.

  Modelled on the JS `supportedLocalesOf()` static methods. All
  formatting modules share the same CLDR locale data, so a single
  top-level function replaces the per-constructor JS methods.

  A locale is supported when one of Localize's supported locales,
  other than the root, is within
  `Localize.LanguageTag.default_distance/0` of it, so it is served
  without falling back to the default locale. Each supported locale
  is returned as the `t:Localize.LanguageTag.t/0` that
  `Localize.validate_locale/1` makes of it, in the requested order and
  with its extensions: `"de-ID"` is supported (its tag's
  `matched_locale_id` is `:de`) while `"ban"` (Balinese, no CLDR data)
  is not. Locales that fail to parse are excluded rather than raising,
  unlike JS.

  ### Arguments

  * `locales` is a locale identifier string, or a list of locale
    identifiers, each a string, an atom or a
    `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, tags}` where `tags` is a list of the validated
    `t:Localize.LanguageTag.t/0` of each supported locale, in the
    requested order.

  * `{:error, exception}` if `locales` is neither a locale
    identifier nor a list.

  ### Examples

      iex> {:ok, tags} = Intl.supported_locales_of(["ban", "id-u-co-pinyin", "de-ID"])
      iex> Enum.map(tags, & &1.matched_locale_id)
      [:id, :de]

      iex> {:ok, [tag]} = Intl.supported_locales_of("en-US")
      iex> tag.matched_locale_id
      :en

  """
  @spec supported_locales_of(String.t() | [String.t() | atom() | Localize.LanguageTag.t()]) ::
          {:ok, [Localize.LanguageTag.t()]} | {:error, Exception.t()}
  def supported_locales_of(locales) when is_binary(locales) do
    supported_locales_of([locales])
  end

  def supported_locales_of(locales) when is_list(locales) do
    supported = Enum.flat_map(locales, &supported_tag/1)

    {:ok, supported}
  end

  def supported_locales_of(locales) do
    {:error, Intl.Helpers.invalid_value(locales, "a locale identifier or a list of them")}
  end

  defp supported_tag(locale) do
    if supported_locale?(locale) do
      validated_tag(locale)
    else
      []
    end
  end

  defp validated_tag(locale) do
    case Localize.validate_locale(locale) do
      {:ok, tag} -> [tag]
      {:error, _reason} -> []
    end
  end

  # Given a distance, `best_match/3` never falls back to the default
  # locale, so a locale only the default would serve is no match.
  defp supported_locale?(locale) do
    supported = Localize.supported_locales()
    distance = Localize.LanguageTag.default_distance()

    case Localize.LanguageTag.best_match(locale, supported, distance) do
      {:ok, matched_locale_id, _score} -> not Localize.LanguageTag.root_locale?(matched_locale_id)
      {:error, _reason} -> false
    end
  end

  @doc """
  Returns the supported values for a given internationalization key.

  ### Arguments

  * `key` is one of `:calendar`, `:collation`, `:currency`,
    `:numbering_system`, `:time_zone`, or `:unit`.

  ### Returns

  * `{:ok, list}` where `list` is a sorted list of supported value
    atoms or strings.

  * `{:error, reason}` if the key is not recognized.

  ### Notes

  `:unit` returns the simple CLDR unit names known to `Localize.Unit`,
  sorted. Every returned name is usable as `Intl.NumberFormat`'s
  `:unit` option. The list diverges from ECMA-402's sanctioned unit
  identifiers in both directions: it carries units JS omits (such as
  `"parsec"`), and it lists only base names, so SI-prefixed and
  compound forms — `"kilometer"`, `"gigabyte"`, `"meter-per-second"` —
  are accepted by `Intl.NumberFormat.format/2` without appearing here.

  ### Examples

      iex> {:ok, calendars} = Intl.supported_values_of(:calendar)
      iex> :gregorian in calendars
      true

      iex> {:ok, systems} = Intl.supported_values_of(:numbering_system)
      iex> :latn in systems
      true

      iex> {:ok, collations} = Intl.supported_values_of(:collation)
      iex> "emoji" in collations
      true

      iex> {:ok, time_zones} = Intl.supported_values_of(:time_zone)
      iex> "Europe/Paris" in time_zones
      true

      iex> {:ok, units} = Intl.supported_values_of(:unit)
      iex> "meter" in units
      true

  """
  @spec supported_values_of(
          :calendar
          | :collation
          | :currency
          | :numbering_system
          | :time_zone
          | :unit
        ) ::
          {:ok, list()} | {:error, term()}
  def supported_values_of(:calendar) do
    {:ok, Localize.known_calendars()}
  end

  def supported_values_of(:collation) do
    # ECMA-402 `supportedValuesOf("collation")` excludes "standard"
    # and "search" from the CLDR inventory (they are selected through
    # the collator's `usage` and default behavior, not as collation
    # values).
    {:ok, Enum.reject(Localize.known_collations(), &(&1 in ["standard", "search"]))}
  end

  def supported_values_of(:time_zone) do
    {:ok, Localize.known_timezones()}
  end

  def supported_values_of(:numbering_system) do
    {:ok, Localize.known_number_systems()}
  end

  def supported_values_of(:currency) do
    {:ok, Localize.Currency.known_currency_codes()}
  end

  def supported_values_of(:unit) do
    units =
      Localize.Unit.known_units_by_category()
      |> Map.values()
      |> Enum.concat()
      |> Enum.uniq()
      |> Enum.sort()

    {:ok, units}
  end

  def supported_values_of(key) do
    {:error,
     ArgumentError.exception(
       "Unsupported key: #{inspect(key)}. " <>
         "Expected one of :calendar, :collation, :currency, :numbering_system, " <>
         ":time_zone, or :unit"
     )}
  end
end
