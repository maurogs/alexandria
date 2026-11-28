# A local, dependency-free first pass that keeps the library useful even before
# a DeepSeek key is configured (and gives the UI something to show while AI runs).
class HeuristicClassifier
  CATEGORY_KEYWORDS = {
    "Inteligencia artificial" => %w[ai llm gpt openai anthropic deepseek machine learning neural modelo inteligencia artificial prompt agente],
    "Programación" => %w[code coding programación ruby rails javascript python rust sql git api developer software],
    "Tecnología" => %w[tech tecnología apple google microsoft startup gadget iphone android browser web internet cloud],
    "Ciencia" => %w[science ciencia physics física biology biología space espacio climate clima research estudio],
    "Diseño" => %w[design diseño ux ui typography tipografía color figma brand branding],
    "Negocios" => %w[business negocio startup marketing finance finanzas economía economy venture producto product],
    "Historia" => %w[history historia ancient antigua roman imperio war guerra siglo],
    "Cultura" => %w[art arte cultura culture music música film cine book libro literature filosofía philosophy],
    "Salud" => %w[health salud medicine medicina sleep sueño exercise ejercicio nutrition nutrición mental],
    "Productividad" => %w[productivity productividad focus hábitos habits time tiempo organización notes],
    "Aprendizaje" => %w[learn aprender curso course tutorial guide guía education educación],
    "Noticias" => %w[news noticias breaking última politics política election],
    "Entretenimiento" => %w[game gaming juego movie película series streaming videojuego]
  }.freeze
  STOPWORDS = %w[
    the and for with that this from your have are was were will can not you all but just about
    into over after before more most some than then them they there what when where which who why how
    una unos unas para como sobre este esta esto estos estas entre cuando donde porque también desde
    hasta desde muy más pero sus sin ser está están hace hacer puede pueden todo toda todos todas
  ].freeze

  def self.call(link)
    new(link).call
  end

  def initialize(link)
    @link = link
    @text = [ link.title, link.description, link.content.to_s[0, 4000], link.site_name, link.domain ].compact.join(" ").downcase
  end

  def call
    @link.assign_attributes(
      category: @link.category.presence || category,
      summary: @link.summary.presence || fallback_summary,
      reading_time: @link.reading_time.presence || reading_time,
      language: @link.language.presence || language,
      difficulty: @link.difficulty.presence || "intermedio"
    )
    @link.ai_status = "skipped" unless @link.user.deepseek_configured?
    @link
  end

  def suggested_tags
    scores = Hash.new(0)
    CATEGORY_KEYWORDS.each do |category, words|
      words.each { |word| scores[category] += 2 if @text.include?(word) }
    end

    words = @text.scan(/[a-záéíóúüñ]{4,}/).uniq.reject { |word| STOPWORDS.include?(word) }
    top_words = words.first(6)
    category_tags = scores.sort_by { |_, score| -score }.first(2).map(&:first)
    (category_tags + top_words).uniq.first(5)
  end

  def category
    scores = Hash.new(0)
    CATEGORY_KEYWORDS.each do |category, words|
      words.each { |word| scores[category] += 1 if @text.include?(word) }
    end
    scores.max_by { |_, score| score }&.first || "Otros"
  end

  private
    def fallback_summary
      text = @link.description.presence || @link.content.to_s.squish
      text.presence&.truncate(320) || "Guardado pendiente de analizar con IA."
    end

    def reading_time
      words = @link.content.to_s.split.length
      return nil if words.zero?
      [ (words / 220.0).ceil, 1 ].max
    end

    def language
      sample = [ @link.title, @link.description ].join(" ").downcase
      spanish = sample.scan(/\b(el|la|los|las|de|que|y|en|un|una|para|con|por|del|es)\b/).size
      english = sample.scan(/\b(the|and|of|to|in|is|are|for|with)\b/).size
      spanish >= english ? "es" : "en"
    end
end
