Code.require_file("../../credo/checks/cldr_calendar_type.ex", __DIR__)

defmodule Intl.Credo.CldrCalendarTypeTest do
  use Credo.Test.Case

  alias Intl.Credo.CldrCalendarType

  setup_all do
    {:ok, _applications} = Application.ensure_all_started(:credo)
    :ok
  end

  defp issues(body) do
    "defmodule Sample do\n#{body}\nend\n"
    |> to_source_file()
    |> run_check(CldrCalendarType)
  end

  describe "reports a literal in a calendar slot" do
    test "the :calendar option of an Intl.DateTimeFormat entry point" do
      assert_issue(issues("def a, do: Intl.DateTimeFormat.format(date(), calendar: :gregorian)"))
      assert_issue(issues("def a, do: Intl.DateTimeFormat.format!(date(), calendar: \"hebrew\")"))

      assert_issue(
        issues("def a, do: Intl.DateTimeFormat.format_to_parts(date(), calendar: :buddhist)")
      )

      assert_issue(
        issues("def a, do: Intl.DateTimeFormat.format_range(from(), to(), calendar: :japanese)")
      )

      assert_issue(
        issues(
          "def a, do: Intl.DateTimeFormat.format_range_to_parts(from(), to(), calendar: :roc)"
        )
      )
    end

    test "a literal that names no calendar is still no calendar module" do
      assert_issue(issues("def a, do: Intl.DateTimeFormat.format(date(), calendar: :bogus)"))
    end

    test "a calendar field of a map" do
      assert_issue(issues("def a, do: %{year: 2024, month: 3, calendar: :gregorian}"))
    end

    test "the default of a calendar argument" do
      assert_issue(issues("def a(date, calendar \\\\ :gregorian), do: {date, calendar}"))
    end
  end

  describe "reports a calendar name given as an argument" do
    test "a CLDR calendar type, as an atom or a string" do
      assert_issue(issues("def a, do: convert(date(), :hebrew)"))
      assert_issue(issues("def a, do: Intl.Something.months(:en, \"islamic-umalqura\")"))
      assert_issue(issues("def a, do: Intl.Something.months(:en, \"gregory\")"))
    end

    test "in an iex> example of a doc" do
      assert_issue(
        issues("""
        @doc \"\"\"
        A function.

            iex> Intl.DateTimeFormat.format(~D[2017-07-10], calendar: :hebrew)

        \"\"\"
        def a, do: 1
        """)
      )
    end

    test "one issue for each name" do
      assert length(issues("def a, do: f(:gregorian, :hebrew, \"persian\")")) == 3
    end
  end

  describe "does not report" do
    test "a calendar module" do
      refute_issues(
        issues("def a, do: Intl.DateTimeFormat.format(date(), calendar: Calendrical.Hebrew)")
      )

      refute_issues(
        issues("def a, do: Intl.DateTimeFormat.format(date(), calendar: Calendar.ISO)")
      )

      refute_issues(issues("def a(calendar \\\\ Calendar.ISO), do: calendar"))
    end

    test "nil, true and false" do
      refute_issues(issues("def a, do: Intl.DateTimeFormat.format(date(), calendar: nil)"))
    end

    test "an atom that names no calendar" do
      refute_issues(issues("def a, do: Intl.DateTimeFormat.format(date(), date_style: :full)"))
      refute_issues(issues("def a, do: Intl.supported_values_of(:calendar)"))
      refute_issues(issues("def a, do: f(:ok, \"text\", nil, true)"))
    end

    test "a calendar code looked up for its display name" do
      refute_issues(
        issues("def a, do: Intl.DisplayNames.of(:gregorian, type: :calendar, locale: :en)")
      )

      refute_issues(issues("def a, do: Intl.DisplayNames.of!(\"gregory\", type: :calendar)"))
    end

    test "a calendar name given to a display name lookup of another type is reported" do
      assert_issue(issues("def a, do: Intl.DisplayNames.of(:gregorian, type: :region)"))
    end

    test "a calendar name compared with a value" do
      refute_issues(issues("def a(calendars), do: :gregorian in calendars"))
    end

    test "a pattern in a function head" do
      refute_issues(issues("def a(:gregorian), do: 1"))
    end

    test "the binding of an exception" do
      refute_issues(issues("def a, do: %Localize.UnknownCalendarError{calendar: :bogus}"))

      refute_issues(
        issues("def a, do: Localize.UnknownCalendarError.exception(calendar: :gregorian)")
      )

      refute_issues(
        issues("def a, do: raise Localize.UnknownCalendarError, calendar: :gregorian")
      )
    end
  end
end
