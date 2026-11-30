defmodule Intl.MixProject do
  use Mix.Project

  @version "1.1.0"

  def project do
    [
      app: :intl,
      version: @version,
      name: "Intl",
      source_url: "https://github.com/elixir-localize/intl",
      docs: docs(),
      deps: deps(),
      description: description(),
      package: package(),
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      dialyzer: [
        plt_add_apps: ~w(mix)a,
        flags: [
          :error_handling,
          :unknown,
          :underspecs,
          :extra_return,
          :missing_return
        ]
      ]
    ]
  end

  def description do
    "An Elixir interface to internationalization functions modelled on " <>
      "the JavaScript Intl API. Delegates to the Localize library for " <>
      "locale-aware formatting of numbers, dates, lists, durations, and more."
  end

  def package do
    [
      maintainers: ["Kip Cole"],
      licenses: ["Apache-2.0"],
      links: links(),
      files: [
        "lib",
        "guides",
        "mix.exs",
        ".formatter.exs",
        "README*",
        "CHANGELOG*",
        "LICENSE*"
      ]
    ]
  end

  def links do
    %{
      "GitHub" => "https://github.com/elixir-localize/intl",
      "Readme" => "https://github.com/elixir-localize/intl/blob/v#{@version}/README.md",
      "Changelog" => "https://github.com/elixir-localize/intl/blob/v#{@version}/CHANGELOG.md"
    }
  end

  def docs do
    [
      source_ref: "v#{@version}",
      main: "readme",
      formatters: ["html", "markdown"],
      extras:
        [
          "README.md",
          "LICENSE.md",
          "CHANGELOG.md"
        ] ++ Path.wildcard("guides/*.md"),
      groups_for_modules: groups_for_modules(),
      groups_for_extras: groups_for_extras(),
      skip_undefined_reference_warnings_on:
        [
          "CHANGELOG.md"
        ] ++ Path.wildcard("guides/*.md")
    ]
  end

  def groups_for_modules do
    [
      Formatting:
        ~r/^Intl\.(NumberFormat|DateTimeFormat|ListFormat|RelativeTimeFormat|DurationFormat)$/,
      "Display Names": ~r/^Intl\.DisplayNames$/,
      Linguistic: ~r/^Intl\.(Collator|PluralRules|Segmenter)$/
    ]
  end

  defp groups_for_extras do
    [
      Guides: [
        "guides/getting_started.md",
        "guides/compatibility.md",
        "guides/comparison_with_localize.md"
      ]
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      # 1.12 renames `cldr_locale_id` to `matched_locale_id`.
      # TODO: path dependency until localize 1.12.0 is on hex; must be
      # `{:localize, "~> 1.12"}` before any commit.
      {:localize, path: "../localize", override: true},
      # TODO: path dependency until unicode_string 2.4.3 (localize ~> 1.12)
      # is on hex; must be `{:unicode_string, "~> 2.4", optional: true}`.
      {:unicode_string, path: "../../unicode/unicode_string", optional: true},
      # Non-ISO calendars for the `Intl.DateTimeFormat` `:calendar` tests.
      # TODO: path dependency until calendrical 2.6.0 is on hex; must be
      # `{:calendrical, "~> 2.6", only: :test}`.
      {:calendrical, path: "../calendrical", only: :test},
      {:ex_doc, "~> 0.34", only: [:dev, :release], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}
    ] ++ maybe_json_polyfill()
  end

  defp maybe_json_polyfill do
    if Code.ensure_loaded?(:json) do
      []
    else
      [{:json_polyfill, "~> 0.2 or ~> 1.0"}]
    end
  end
end
