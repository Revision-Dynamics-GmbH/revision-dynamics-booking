defmodule Tymeslot.Emails.RdSalutation do
  @moduledoc """
  Revision Dynamics (28.11.2026): the salutation of a guest email.

  Upstream greets the guest with a gender-neutral "Sehr geehrte/r <Name>,".
  Revision Dynamics writes "Sehr geehrte Frau <Nachname>," or "Sehr geehrter
  Herr <Nachname>,", so the booking form asks for the salutation in the
  optional question "Anrede" (custom field id `rd-anrede`, options `frau`,
  `herr`, `keine`). Without an answer, as for on-site visits booked on the
  website, the greeting is "Guten Tag <voller Name>,".

  `name/1` returns the text that goes in front of the comma. The German
  translations of the greeting msgids are "%{name}," so the whole salutation
  comes from here; in English the msgid "Dear %{name}," stays and this
  returns "Ms <surname>", "Mr <surname>" or the full name.
  """

  @field_id "rd-anrede"

  @doc "The salutation for `details` (appointment details or a meeting)."
  @spec name(map()) :: String.t()
  def name(details) do
    full = details |> Map.get(:attendee_name) |> to_string() |> String.trim()
    words = String.split(full, ~r/\s+/, trim: true)
    titles = Enum.filter(words, &Regex.match?(~r/^(dr|prof)\.?$/i, &1))
    surname = Enum.join(titles ++ [List.last(words) || full], " ")

    case {german?(), choice(details), full} do
      {_german, _choice, ""} -> fallback()
      {true, "frau", _} -> "Sehr geehrte Frau " <> surname
      {true, "herr", _} -> "Sehr geehrter Herr " <> surname
      {true, _other, _} -> "Guten Tag " <> full
      {false, "frau", _} -> "Ms " <> surname
      {false, "herr", _} -> "Mr " <> surname
      {false, _other, _} -> full
    end
  end

  defp fallback, do: if(german?(), do: "Guten Tag", else: "Sir or Madam")

  defp choice(details) do
    case Map.get(details, :custom_field_answers) do
      %{} = answers -> Map.get(answers, @field_id) || Map.get(answers, String.to_atom(@field_id))
      _other -> nil
    end
  end

  defp german?, do: String.starts_with?(Gettext.get_locale(TymeslotWeb.Gettext), "de")
end
