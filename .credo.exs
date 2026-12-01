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
#   adapted from Calendrical's) reports, in `lib/`, an atom or string
#   literal in a calendar slot (a `calendar:` option or field, a
#   `calendar` default) and a CLDR calendar name, read from
#   `Localize.Calendar.known_calendars/0`, given as an argument of any
#   call, in code and in `iex>` examples. A calendar is a module, never a CLDR calendar type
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
          {Intl.Credo.CldrCalendarType, files: %{included: ["lib/"]}}
        ]
      }
    }
  ]
}
