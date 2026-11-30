# Credo configuration for Intl.
#
# Mirrors the Localize policy: strict, with `Design.AliasUsage` disabled.
# Intl delegates to Localize and fully qualifies many calls because module
# names such as `Localize.Number` and `Localize.DateTime` read more clearly
# at the call site than an alias, and because trailing segments such as
# `Number`, `List` and `DateTime` shadow the standard library when aliased.
# Alias Localize submodules opportunistically where the trailing segment
# does not clash, never as a bulk conversion.
#
# Policy decision (December 1st, 2026):
#
# * `Intl.Credo.CldrCalendarType` (`credo/checks/cldr_calendar_type.ex`,
#   adapted from Localize's) reports an atom or string literal in a
#   calendar slot of `lib/`: a `calendar:` option or field, a `calendar`
#   default, the calendar argument of a function below, and the same in
#   `iex>` examples. A calendar is a module, never a CLDR calendar type
#   (rule 10 of the system `CLAUDE.md`). Tests are not read, since they
#   pass CLDR types to show them refused.
%{
  configs: [
    %{
      name: "default",
      strict: true,
      files: %{
        included: ["lib/", "test/", "credo/"]
      },
      requires: ["credo/checks/cldr_calendar_type.ex"],
      checks: %{
        disabled: [
          {Credo.Check.Design.AliasUsage, []}
        ],
        extra: [
          {Intl.Credo.CldrCalendarType,
           files: %{included: ["lib/"]},
           calendar_functions:
             for(
               name <- [
                 :eras,
                 :quarters,
                 :months,
                 :days,
                 :day_periods,
                 :cyclic_years,
                 :month_patterns
               ],
               do: {"Localize.Calendar", name, 1}
             ) ++
               [
                 {"Localize.DateTime", :numeric_separators, 1},
                 {"Localize.Calendar", :validate_calendar, 0}
               ]}
        ]
      }
    }
  ]
}
