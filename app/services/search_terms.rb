# Turns a natural-language question into searchable terms, removing stopwords
# and adding a few Spanish/English equivalences that are common in a personal
# library (guitarra/guitar, púa/pick, música/music…).
class SearchTerms
  STOPWORDS = %w[
    que qué como cómo cuando donde dónde cual cuál cuales cuáles quien quién
    cosas cosa algo algun alguno alguna algunos algunas mis mi me tengo tienes
    hay sobre de del la el los las un una unos unas en y o para por con sin
    dime busca buscar quiero saber enlaces enlace link links guardado guardados
    guardadas tengo tengo hay esta este esto estos estas ese esa eso
    the and for with that this from your have are was were will can not you all
    about into over after before more most some than then them they there what
    when where which who why how links saved
  ].freeze

  SYNONYMS = {
    "guitarra" => %w[guitar guitars],
    "guitarras" => %w[guitar guitars],
    "guitar" => %w[guitarra guitars],
    "guitars" => %w[guitar guitarra],
    "pua" => %w[pick plectrum],
    "puas" => %w[pick plectrum picks],
    "plectro" => %w[pick plectrum],
    "musica" => %w[music],
    "music" => %w[musica],
    "cancion" => %w[song],
    "canciones" => %w[song songs],
    "acorde" => %w[chord],
    "acordes" => %w[chord chords],
    "tablatura" => %w[tab tabs tablature],
    "tablaturas" => %w[tab tabs tablature],
    "amplificador" => %w[amp amplifier],
    "amplificadores" => %w[amp amplifier],
    "bateria" => %w[drums],
    "piano" => %w[keyboard],
    "teclado" => %w[keyboard piano],
    "diseno" => %w[design],
    "programacion" => %w[programming code],
    "inteligencia" => %w[intelligence ai],
    "ia" => %w[ai],
    "video" => %w[video youtube],
    "videos" => %w[video youtube],
    "libro" => %w[book reading],
    "libros" => %w[book reading],
    "ciudad" => %w[city],
    "ciudades" => %w[city],
    "vivienda" => %w[housing],
    "dinero" => %w[money finance],
    "trading" => %w[markets finance],
    "salud" => %w[health],
    "sueno" => %w[sleep]
  }.freeze

  def self.call(query)
    normalize(query)
      .scan(/[a-z0-9]{2,}/)
      .reject { |word| STOPWORDS.include?(word) }
      .flat_map { |word| [ word ] + Array(SYNONYMS[word]) }
      .uniq
      .first(16)
  end

  def self.normalize(text)
    I18n.transliterate(text.to_s.downcase)
  end
end
