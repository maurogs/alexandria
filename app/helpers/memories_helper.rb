module MemoriesHelper
  KIND_ICONS = {
    "note" => "file-text", "object" => "box", "place" => "map-pin",
    "event" => "calendar", "secret" => "lock"
  }.freeze

  def memory_kind_icon(kind)
    KIND_ICONS.fetch(kind.to_s, "file-text")
  end

  def memory_tab_icon(tab)
    { "upcoming" => "calendar", "notes" => "file-text", "objects" => "box",
      "places" => "map-pin", "secrets" => "lock" }.fetch(tab.to_s, "bell")
  end

  def memory_empty_title(tab)
    {
      "upcoming" => "No hay eventos próximos",
      "notes" => "Todavía no hay notas",
      "objects" => "Todavía no sabes dónde está nada",
      "places" => "Todavía no hay lugares",
      "secrets" => "Tu bóveda está vacía"
    }.fetch(tab.to_s, "Todavía no hay recuerdos")
  end

  def memory_empty_description(tab)
    {
      "upcoming" => "Envía al bot una foto de una entrada, un cartel o una fecha, o crea un evento a mano.",
      "notes" => "Envía un audio o escribe «recuérdame…» al bot. También puedes crear una nota aquí.",
      "objects" => "Haz una foto a un objeto y dile al bot dónde lo guardas. Luego podrás preguntar «¿dónde está…?».",
      "places" => "Guarda un restaurante o un sitio que te guste, con su dirección o un pin.",
      "secrets" => "Guarda el WiFi de casa o una contraseña. Se cifran y no se envían a la IA."
    }.fetch(tab.to_s, "Crea tu primer recuerdo o envíale una foto al bot de Telegram.")
  end

  def memory_tab_for(memory)
    { "event" => "upcoming", "note" => "notes", "object" => "objects",
      "place" => "places", "secret" => "secrets" }.fetch(memory.kind.to_s, "upcoming")
  end

  def memory_date_badge(memory)
    time = memory.next_occurrence_at
    return [ "—", "" ] if time.blank?

    [ time.in_time_zone.strftime("%-d"), time.in_time_zone.strftime("%b").delete(".").upcase ]
  end
end
