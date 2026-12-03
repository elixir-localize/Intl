defmodule Intl.InvalidInputTest do
  use ExUnit.Case, async: true

  # Every public function returns an error tuple, never raises, for
  # options that are not a keyword list and for arguments of the wrong
  # type.

  @invalid_options [nil, "en", [:locale], %{locale: :en}, 1]

  defp calls do
    [
      {"Collator.compare/3", &Intl.Collator.compare("a", "b", &1)},
      {"Collator.sort/2", &Intl.Collator.sort(["b", "a"], &1)},
      {"DateTimeFormat.format/2", &Intl.DateTimeFormat.format(~D[2024-01-01], &1)},
      {"DateTimeFormat.format_to_parts/2",
       &Intl.DateTimeFormat.format_to_parts(~D[2024-01-01], &1)},
      {"DateTimeFormat.format_range/3",
       &Intl.DateTimeFormat.format_range(~D[2024-01-01], ~D[2024-01-05], &1)},
      {"DateTimeFormat.format_range_to_parts/3",
       &Intl.DateTimeFormat.format_range_to_parts(~D[2024-01-01], ~D[2024-01-05], &1)},
      {"DisplayNames.of/2", &Intl.DisplayNames.of("US", &1)},
      {"DurationFormat.format/2", &Intl.DurationFormat.format(%{hours: 2}, &1)},
      {"DurationFormat.format_to_parts/2", &Intl.DurationFormat.format_to_parts(%{hours: 2}, &1)},
      {"ListFormat.format/2", &Intl.ListFormat.format(["a", "b"], &1)},
      {"ListFormat.format_to_parts/2", &Intl.ListFormat.format_to_parts(["a", "b"], &1)},
      {"NumberFormat.format/2", &Intl.NumberFormat.format(1, &1)},
      {"NumberFormat.format_to_parts/2", &Intl.NumberFormat.format_to_parts(1, &1)},
      {"NumberFormat.format_range/3", &Intl.NumberFormat.format_range(1, 2, &1)},
      {"NumberFormat.format_range_to_parts/3",
       &Intl.NumberFormat.format_range_to_parts(1, 2, &1)},
      {"PluralRules.select/2", &Intl.PluralRules.select(1, &1)},
      {"PluralRules.select_range/3", &Intl.PluralRules.select_range(1, 2, &1)},
      {"RelativeTimeFormat.format/3", &Intl.RelativeTimeFormat.format(1, :day, &1)},
      {"RelativeTimeFormat.format_to_parts/3",
       &Intl.RelativeTimeFormat.format_to_parts(1, :day, &1)},
      {"Segmenter.segment/2", &Intl.Segmenter.segment("a b", &1)},
      {"Segmenter.segment_with_metadata/2", &Intl.Segmenter.segment_with_metadata("a b", &1)}
    ]
  end

  test "every function returns an error for options that are not a keyword list" do
    for {name, call} <- calls(), options <- @invalid_options do
      assert {:error, %Localize.InvalidValueError{value: ^options}} = call.(options), name
    end
  end

  test "get_canonical_locales/1 and supported_locales_of/1 refuse a non-list" do
    for locales <- [nil, 1, %{}, {:en}] do
      assert {:error, %Localize.InvalidValueError{value: ^locales}} =
               Intl.get_canonical_locales(locales)

      assert {:error, %Localize.InvalidValueError{value: ^locales}} =
               Intl.supported_locales_of(locales)
    end
  end

  test "Segmenter refuses a value that is not a string" do
    for value <- [nil, 1, :atom, ["a"]] do
      assert {:error, %Localize.InvalidValueError{value: ^value}} = Intl.Segmenter.segment(value)

      assert {:error, %Localize.InvalidValueError{value: ^value}} =
               Intl.Segmenter.segment_with_metadata(value, granularity: :word)
    end
  end

  test "DurationFormat refuses a value that is neither a duration nor a map" do
    for value <- [nil, 1, "2 hours", [hours: 2]] do
      assert {:error, %Localize.InvalidValueError{value: ^value}} =
               Intl.DurationFormat.format(value)

      assert {:error, %Localize.InvalidValueError{value: ^value}} =
               Intl.DurationFormat.format_to_parts(value)
    end
  end

  test "DurationFormat refuses a field value that is not a non-negative integer" do
    for value <- [nil, "2", :two, [], %{}, -1, 1.5, Decimal.new(2)] do
      assert {:error, %Localize.InvalidValueError{value: {:hour, ^value}}} =
               Intl.DurationFormat.format(%{hours: value}, locale: :en)

      assert {:error, %Localize.InvalidValueError{value: {:minute, ^value}}} =
               Intl.DurationFormat.format_to_parts(%{minutes: value}, locale: :en)
    end
  end

  test "DurationFormat refuses a key that names no duration unit" do
    for key <- [:weeks, :milliseconds, "hours"] do
      assert {:error, %Localize.InvalidValueError{value: {^key, 2}}} =
               Intl.DurationFormat.format(%{key => 2}, locale: :en)
    end
  end
end
