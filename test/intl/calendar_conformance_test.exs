defmodule Intl.CalendarConformanceTest do
  @moduledoc """
  A calendar a caller supplies is always a calendar module, never a CLDR
  calendar type (rule 10 of the system `CLAUDE.md`). Every public function
  that takes a calendar, as an argument or a `:calendar` option, refuses
  `:gregorian`, `"gregorian"`, `:hebrew` and a module that is no calendar,
  and accepts `Calendar.ISO` and `Calendrical.Gregorian`.

  The functions are found in the compiled documentation: a `:calendar`
  option or a `calendar` argument in a function's doc or signature, or a
  doc that refers to such a function for its options (`Same as
  `format/2``, `Accepts the same options as `format/2``), followed until
  nothing more is found. A function found there and missing from
  `calls/0` fails the test, as does one listed there that takes no
  calendar any more.

  A CLDR calendar name that names no calendar, such as the code
  `Intl.DisplayNames.of/2` takes for `type: :calendar`, is not a calendar
  argument and is not held to this.

  """

  use ExUnit.Case, async: true

  alias Intl.DateTimeFormat

  @refused [:gregorian, "gregorian", :hebrew, Enum]
  @accepted [Calendar.ISO, Calendrical.Gregorian]

  @date ~D[2017-07-10]
  @range_end ~D[2017-07-15]

  # Each function, called with a calendar, and how it answers: an
  # `{:ok, _}` or `{:error, _}` tuple, or a value or a raise.
  defp calls do
    %{
      {DateTimeFormat, :format, 2} =>
        {:tuple, &DateTimeFormat.format(@date, locale: :en, calendar: &1)},
      {DateTimeFormat, :format!, 2} =>
        {:raise, &DateTimeFormat.format!(@date, locale: :en, calendar: &1)},
      {DateTimeFormat, :format_to_parts, 2} =>
        {:tuple, &DateTimeFormat.format_to_parts(@date, locale: :en, calendar: &1)},
      {DateTimeFormat, :format_to_parts!, 2} =>
        {:raise, &DateTimeFormat.format_to_parts!(@date, locale: :en, calendar: &1)},
      {DateTimeFormat, :format_range, 3} =>
        {:tuple, &DateTimeFormat.format_range(@date, @range_end, locale: :en, calendar: &1)},
      {DateTimeFormat, :format_range!, 3} =>
        {:raise, &DateTimeFormat.format_range!(@date, @range_end, locale: :en, calendar: &1)},
      {DateTimeFormat, :format_range_to_parts, 3} =>
        {:tuple,
         &DateTimeFormat.format_range_to_parts(@date, @range_end, locale: :en, calendar: &1)},
      {DateTimeFormat, :format_range_to_parts!, 3} =>
        {:raise,
         &DateTimeFormat.format_range_to_parts!(@date, @range_end, locale: :en, calendar: &1)}
    }
  end

  test "every public function that takes a calendar is held to the rule" do
    found = calendar_taking()
    listed = MapSet.new(Map.keys(calls()))

    missing = MapSet.difference(found, listed)
    stale = MapSet.difference(listed, found)

    assert Enum.empty?(missing),
           "these take a calendar and are missing from calls/0: #{inspect(MapSet.to_list(missing))}"

    assert Enum.empty?(stale),
           "these are in calls/0 and take no calendar: #{inspect(MapSet.to_list(stale))}"
  end

  for calendar <- @refused do
    test "every function refuses #{inspect(calendar)}" do
      for {function, {answer, call}} <- calls() do
        assert_refused(answer, call, unquote(calendar), function)
      end
    end
  end

  for calendar <- @accepted do
    test "every function accepts #{inspect(calendar)}" do
      for {function, {answer, call}} <- calls() do
        assert_accepted(answer, call, unquote(calendar), function)
      end
    end
  end

  defp assert_refused(:tuple, call, calendar, function) do
    assert {:error, %Localize.UnknownCalendarError{calendar: ^calendar}} = call.(calendar),
           "#{inspect(function)} did not refuse #{inspect(calendar)}"
  end

  defp assert_refused(:raise, call, calendar, function) do
    error = assert_raise Localize.UnknownCalendarError, fn -> call.(calendar) end

    assert error.calendar == calendar,
           "#{inspect(function)} raised for #{inspect(error.calendar)}, not #{inspect(calendar)}"
  end

  defp assert_accepted(:tuple, call, calendar, function) do
    assert {:ok, _answer} = call.(calendar),
           "#{inspect(function)} did not accept #{inspect(calendar)}"
  end

  defp assert_accepted(:raise, call, calendar, function) do
    refute match?({:error, _reason}, call.(calendar)),
           "#{inspect(function)} did not accept #{inspect(calendar)}"
  end

  # ── The functions that take a calendar, from the documentation ────────

  defp calendar_taking do
    {:ok, modules} = :application.get_key(:intl, :modules)
    functions = Enum.flat_map(modules, &documented_functions/1)

    direct =
      for {function, signature, text} <- functions,
          direct?(signature, text),
          into: MapSet.new() do
        function
      end

    with_inherited(functions, direct)
  end

  defp documented_functions(module) do
    case Code.fetch_docs(module) do
      {:docs_v1, _anno, _language, _format, %{}, _metadata, entries} ->
        for {{:function, name, arity}, _anno, signature, %{"en" => text}, _meta} <- entries do
          {{module, name, arity}, signature, text}
        end

      _hidden_or_none ->
        []
    end
  end

  defp direct?(signature, text) do
    Regex.match?(~r/^\s*\* `:?calendar`/m, text) or
      Enum.any?(signature, &Regex.match?(~r/[(,]\s*calendar\b/, &1))
  end

  # A function whose doc refers to a calendar-taking function of its own
  # module for its options takes a calendar too; repeated until no more
  # are found, since the references chain.
  defp with_inherited(functions, found) do
    grown =
      for {function, _signature, text} <- functions,
          MapSet.member?(found, function) or inherits?(function, text, found),
          into: MapSet.new() do
        function
      end

    if MapSet.equal?(grown, found) do
      found
    else
      with_inherited(functions, grown)
    end
  end

  defp inherits?({module, _name, _arity}, text, found) do
    ~r/(?:Same as|same\s+options\s+as)\s+`([a-z_0-9]+[!?]?)\/(\d+)`/
    |> Regex.scan(text, capture: :all_but_first)
    |> Enum.any?(&referenced?(&1, module, found))
  end

  defp referenced?([name, arity], module, found) do
    Enum.any?(found, &named?(&1, module, name, arity))
  end

  defp named?({module, function, arity}, module, name, written_arity) do
    Atom.to_string(function) == name and Integer.to_string(arity) == written_arity
  end

  defp named?(_function, _module, _name, _arity) do
    false
  end
end
