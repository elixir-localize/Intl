defmodule IntlTest do
  use ExUnit.Case
  doctest Intl

  describe "supported_values_of(:collation)" do
    test "excludes standard and search per ECMA-402" do
      {:ok, collations} = Intl.supported_values_of(:collation)

      refute "standard" in collations
      refute "search" in collations
      assert "emoji" in collations
      assert "phonebk" in collations
      assert collations == Enum.sort(collations)
    end
  end

  describe "supported_values_of(:unit)" do
    test "returns a flat sorted list, not a map of categories" do
      {:ok, units} = Intl.supported_values_of(:unit)

      assert is_list(units)
      assert Enum.all?(units, &is_binary/1)
      assert units == Enum.sort(units)
      assert units == Enum.uniq(units)
      assert "meter" in units
      assert "byte" in units
    end

    # Localize before 1.14.0 lists base names only. Localize 1.14.0 also
    # lists the prefixed and compound units CLDR names, such as "kilometer".
    test "lists unit identifiers, not plurals; prefixed forms format" do
      {:ok, units} = Intl.supported_values_of(:unit)

      refute "kilometers" in units

      assert {:ok, _} =
               Intl.NumberFormat.format(1, locale: :en, style: :unit, unit: "kilometer")
    end

    test "every returned unit is accepted by NumberFormat" do
      {:ok, units} = Intl.supported_values_of(:unit)

      for unit <- units do
        assert {:ok, _} = Intl.NumberFormat.format(1, locale: :en, style: :unit, unit: unit)
      end
    end
  end

  describe "supported_locales_of/1" do
    test "excludes the root and locales that do not validate, without raising" do
      assert {:ok, []} = Intl.supported_locales_of(["und", "root", "xx", "", nil, 42])
    end

    test "excludes locales only the default locale would serve" do
      configured = Localize.supported_locales()

      on_exit(fn ->
        Localize.put_supported_locales(configured)
      end)

      :ok = Localize.put_supported_locales([:en, :fr])

      assert {:ok, tags} = Intl.supported_locales_of(["de-ID", "fr-CA", "ban", "en-AU", "pt-BR"])
      assert tags == validated(["fr-CA", "en-AU"])
      assert Enum.map(tags, & &1.matched_locale_id) == [:fr, :en]
    end

    test "returns validated language tags with their extensions" do
      assert {:ok, [%Localize.LanguageTag{} = tag]} = Intl.supported_locales_of([:"de-ID"])
      assert tag.matched_locale_id == :de

      assert {:ok, [%Localize.LanguageTag{} = tag]} = Intl.supported_locales_of("id-u-co-pinyin")
      assert [tag] == validated(["id-u-co-pinyin"])
      assert tag.matched_locale_id == :id
    end
  end

  defp validated(locales) do
    Enum.map(locales, fn locale ->
      {:ok, tag} = Localize.validate_locale(locale)
      tag
    end)
  end

  describe "supported_values_of/1" do
    test "unknown key returns an error" do
      assert {:error, %ArgumentError{}} = Intl.supported_values_of(:nonsense)
    end
  end
end
