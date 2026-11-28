# Optional demo data: `DEMO=true bin/rails db:seed`
# Never runs by default so a real library always starts clean.
if ENV["DEMO"] == "true"
  user = User.find_or_initialize_by(email_address: ENV.fetch("DEMO_EMAIL", "mauro@example.com"))
  user.name = ENV.fetch("DEMO_NAME", "Mauro")
  user.password = ENV.fetch("DEMO_PASSWORD", "alexandria123")
  user.password_confirmation = user.password
  user.save!

  images = {
    desk: "https://images.unsplash.com/photo-1499750310107-5fef28a66643?w=1000&q=80&auto=format&fit=crop",
    circuit: "https://images.unsplash.com/photo-1518770660439-4636190af475?w=1000&q=80&auto=format&fit=crop",
    code: "https://images.unsplash.com/photo-1461749280684-dccba630e2f6?w=1000&q=80&auto=format&fit=crop",
    books: "https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=1000&q=80&auto=format&fit=crop",
    library: "https://images.unsplash.com/photo-1507842217343-583bb7270b66?w=1000&q=80&auto=format&fit=crop",
    earth: "https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1000&q=80&auto=format&fit=crop",
    laptop: "https://images.unsplash.com/photo-1498050108023-c5249f4df085?w=1000&q=80&auto=format&fit=crop",
    matrix: "https://images.unsplash.com/photo-1526374965328-7f61d4dc18c5?w=1000&q=80&auto=format&fit=crop"
  }

  samples = [
    {
      url: "https://www.themarginalian.org/2023/01/01/ursula-k-le-guin-reading/",
      title: "Ursula K. Le Guin on the Magic of Reading",
      description: "A meditation on why reading is not an escape from life but a deeper way of inhabiting it.",
      summary: "Le Guin defiende la lectura como una forma de atención radical: no un refugio, sino una práctica que ensancha nuestra experiencia del mundo. El texto conecta la imaginación con la responsabilidad moral y el placer de habitar otras vidas.",
      key_points: [
        "Leer es una práctica activa de empatía, no un consumo pasivo de historias.",
        "La imaginación nos entrena para habitar perspectivas ajenas y tomar mejores decisiones.",
        "Una biblioteca personal es un mapa de las preguntas que todavía nos acompañan."
      ],
      category: "Cultura", content_type: "article", reading_time: 7, difficulty: "intermedio",
      sentiment: "positivo", language: "en", site_name: "The Marginalian", author: "Maria Popova",
      domain: "themarginalian.org", image_url: images[:books],
      tags: [ "lectura", "literatura", "imaginación", "cultura" ],
      created_days_ago: 1, status: "unread", favorite: true, ai_status: "completed"
    },
    {
      url: "https://www.youtube.com/watch?v=arj7oStGLkU",
      title: "Inside the mind of a master procrastinator",
      description: "Tim Urban explota de humor la anatomía de la procrastinación y el papel del pánico en nuestras vidas.",
      summary: "Una charla divertida y afilada sobre el «mono de la gratificación instantánea» y la «bestia del pánico» que conviven en nuestra cabeza. La conclusión: el tiempo es finito y merece la pena mirar el calendario de verdad.",
      key_points: [
        "La procrastinación tiene una lógica interna: sustituimos tareas ambiguas por recompensas inmediatas.",
        "El pánico solo aparece cuando la fecha límite es real, no cuando el objetivo es personal.",
        "Visualizar la vida en semanas ayuda a recuperar perspectiva y prioridades."
      ],
      category: "Productividad", content_type: "video", reading_time: 14, difficulty: "principiante",
      sentiment: "neutral", language: "en", site_name: "YouTube", author: "Tim Urban",
      domain: "youtube.com", image_url: "https://i.ytimg.com/vi/arj7oStGLkU/hqdefault.jpg",
      tags: [ "procrastinación", "productividad", "psicología", "tiempo" ],
      created_days_ago: 2, status: "reading", ai_status: "completed"
    },
    {
      url: "https://www.reddit.com/r/ExperiencedDevs/comments/1c0x2h/how_do_you_keep_learning_as_a_senior_engineer/",
      title: "How do you keep learning as a senior engineer?",
      description: "Una conversación honesta sobre el aprendizaje cuando ya no hay tutoriales que te lleven de la mano.",
      summary: "Ingenieros con años de experiencia comparten sus estrategias: leer código ajeno, escribir postmortems, construir herramientas pequeñas y enseñar lo aprendido. La idea recurrente es que el aprendizaje se diseña, no se espera.",
      key_points: [
        "Reserva tiempo protegido para explorar, aunque no tenga un objetivo inmediato.",
        "Aprender de sistemas reales en producción enseña más que cualquier curso.",
        "Explicar lo aprendido a otros consolida el conocimiento y revela lagunas."
      ],
      category: "Programación", content_type: "post", reading_time: 9, difficulty: "intermedio",
      sentiment: "positivo", language: "en", site_name: "Reddit", author: "u/ExperiencedDevs",
      domain: "reddit.com", image_url: images[:code],
      tags: [ "aprendizaje", "carrera", "programación", "seniority" ],
      created_days_ago: 3, status: "unread", favorite: false, ai_status: "completed"
    },
    {
      url: "https://github.com/rails/rails",
      title: "rails/rails: Ruby on Rails",
      description: "Full-stack web framework optimized for programmer happiness and sustainable productivity.",
      summary: "El repositorio canónico de Rails: convenciones claras, herramientas integradas y una comunidad enorme. Útil como referencia para leer código de producción y entender cómo se toman decisiones en un framework maduro.",
      key_points: [
        "Rails 8 integra Solid Queue, Solid Cache y Solid Cable para reducir dependencias externas.",
        "El código está organizado en componentes independientes y con convenciones muy estables.",
        "Los guías y changelogs del repositorio son una fuente de aprendizaje continua."
      ],
      category: "Programación", content_type: "repo", reading_time: 12, difficulty: "avanzado",
      sentiment: "positivo", language: "en", site_name: "GitHub", author: "Rails Core Team",
      domain: "github.com", image_url: images[:laptop],
      tags: [ "rails", "ruby", "open source", "desarrollo web" ],
      created_days_ago: 4, status: "unread", favorite: true, ai_status: "completed"
    },
    {
      url: "https://deepmind.google/discover/blog/a-generalist-agent-for-3d-virtual-environments/",
      title: "A generalist agent for 3D virtual environments",
      description: "DeepMind presenta un agente capaz de aprender tareas diversas dentro de entornos 3D.",
      summary: "El artículo describe un agente generalista entrenado con datos multimodales que puede navegar, razonar y actuar en entornos virtuales complejos. La clave es la combinación de memoria a largo plazo y aprendizaje por refuerzo a gran escala.",
      key_points: [
        "Un mismo modelo puede transferir habilidades entre tareas y entornos distintos.",
        "La memoria a largo plazo reduce la necesidad de reentrenar para cada escenario.",
        "Los entornos 3D permiten evaluar razonamiento espacial de forma reproducible."
      ],
      category: "Inteligencia artificial", content_type: "article", reading_time: 11, difficulty: "avanzado",
      sentiment: "neutral", language: "en", site_name: "Google DeepMind", author: "DeepMind",
      domain: "deepmind.google", image_url: images[:matrix],
      tags: [ "ia", "agentes", "aprendizaje por refuerzo", "investigación" ],
      created_days_ago: 5, status: "unread", favorite: false, ai_status: "completed"
    },
    {
      url: "https://www.nngroup.com/articles/design-systems-101/",
      title: "Design systems 101",
      description: "What a design system is, why it matters, and how to keep it from becoming shelfware.",
      summary: "Una introducción clara a los design systems: tokens, componentes, documentación y gobernanza. El mensaje central es que un sistema de diseño es un producto interno que necesita mantenimiento y adopción real.",
      key_points: [
        "Los tokens son el contrato semántico entre diseño y código.",
        "Sin gobernanza y documentación, el sistema se degrada en semanas.",
        "Mide la adopción con datos de uso, no con la existencia de la librería."
      ],
      category: "Diseño", content_type: "article", reading_time: 8, difficulty: "intermedio",
      sentiment: "positivo", language: "en", site_name: "Nielsen Norman Group", author: "NN/g",
      domain: "nngroup.com", image_url: images[:desk],
      tags: [ "diseño", "design systems", "ux", "componentes" ],
      created_days_ago: 6, status: "reading", favorite: true, ai_status: "completed"
    },
    {
      url: "https://arxiv.org/abs/1706.03762",
      title: "Attention Is All You Need",
      description: "The original Transformer paper that changed the trajectory of machine learning.",
      summary: "El paper que introdujo la arquitectura Transformer basada únicamente en mecanismos de atención. Sustituye la recurrencia por atención paralelizable, lo que permite entrenar modelos mucho más grandes y rápidos.",
      key_points: [
        "La auto-atención permite modelar dependencias largas sin recurrencia.",
        "La paralelización del entrenamiento fue clave para escalar los modelos.",
        "El Transformer se convirtió en la base de casi todos los LLM modernos."
      ],
      category: "Inteligencia artificial", content_type: "paper", reading_time: 48, difficulty: "avanzado",
      sentiment: "positivo", language: "en", site_name: "arXiv", author: "Vaswani et al.",
      domain: "arxiv.org", image_url: images[:earth],
      tags: [ "transformers", "ia", "paper", "atención" ],
      created_days_ago: 7, status: "unread", favorite: false, ai_status: "completed"
    },
    {
      url: "https://www.worksinprogress.co/issue/why-cities-keep-getting-more-expensive/",
      title: "Why cities keep getting more expensive",
      description: "An essay about housing supply, zoning, and the invisible costs of a beautiful city.",
      summary: "El ensayo explica cómo las restricciones de oferta y el zoning convierten la belleza urbana en un bien escaso. La conclusión incómoda: proteger cada rincón de una ciudad puede expulsar a las personas que la hacen viva.",
      key_points: [
        "La oferta de vivienda responde lentamente a la demanda por barreras regulatorias.",
        "El zoning protege barrios pero limita densidad y acceso.",
        "Sin construcción, la mejora urbana se traduce en rentas más altas."
      ],
      category: "Negocios", content_type: "article", reading_time: 16, difficulty: "intermedio",
      sentiment: "crítico", language: "en", site_name: "Works in Progress", author: "Works in Progress",
      domain: "worksinprogress.co", image_url: images[:library],
      tags: [ "ciudades", "vivienda", "economía", "urbanismo" ],
      created_days_ago: 8, status: "unread", favorite: false, ai_status: "completed"
    },
    {
      url: "https://overreacted.io/a-complete-guide-to-useeffect/",
      title: "A complete guide to useEffect",
      description: "Dan Abramov's deep dive into effects, closures and the mental model behind React hooks.",
      summary: "Una explicación larga y pedagógica de useEffect que en realidad habla de algo más profundo: cómo pensar en sincronización en lugar de ciclos de vida. Útil incluso si no escribes React a diario.",
      key_points: [
        "Los efectos sincronizan el estado con el mundo exterior, no son callbacks de ciclo de vida.",
        "Las dependencias deben reflejar todo lo que se lee dentro del efecto.",
        "Pensar en cada render como una instantánea evita muchos bugs de closures."
      ],
      category: "Programación", content_type: "article", reading_time: 34, difficulty: "avanzado",
      sentiment: "positivo", language: "en", site_name: "overreacted.io", author: "Dan Abramov",
      domain: "overreacted.io", image_url: images[:code],
      tags: [ "react", "javascript", "frontend", "hooks" ],
      created_days_ago: 9, status: "archived", favorite: false, ai_status: "completed"
    },
    {
      url: "https://waitbutwhy.com/2013/08/putting-time-in-perspective.html",
      title: "Putting time in perspective",
      description: "A visual reminder of how short a human life is and why scale matters.",
      summary: "Una pieza visual que compara la escala del tiempo humano con la historia del universo. No busca angustiar, sino ayudar a dimensionar lo que merece atención.",
      key_points: [
        "Nuestra intuición sobre el tiempo está mal calibrada.",
        "Ver la vida en semanas hace tangible su duración.",
        "La perspectiva no quita urgencia: la reasigna."
      ],
      category: "Productividad", content_type: "article", reading_time: 6, difficulty: "principiante",
      sentiment: "neutral", language: "en", site_name: "Wait But Why", author: "Tim Urban",
      domain: "waitbutwhy.com", image_url: images[:desk],
      tags: [ "tiempo", "perspectiva", "productividad" ],
      created_days_ago: 10, status: "unread", favorite: true, ai_status: "completed"
    },
    {
      url: "https://www.nytimes.com/2024/03/01/technology/ai-reading-habits.html",
      title: "How AI is quietly changing the way we read",
      description: "A look at summarization tools and what gets lost when we outsource attention.",
      summary: "El artículo explora el auge de los resúmenes generados por IA y advierte de un riesgo: ganar tiempo perdiendo el roce con las ideas. La lectura profunda, argumenta, entrena una paciencia que ninguna sinopsis sustituye.",
      key_points: [
        "Los resúmenes son útiles para decidir qué leer, no para sustituir la lectura.",
        "La fricción cognitiva es parte del aprendizaje, no un defecto.",
        "La IA puede aumentar la atención si se usa como filtro, no como atajo."
      ],
      category: "Cultura", content_type: "article", reading_time: 10, difficulty: "intermedio",
      sentiment: "crítico", language: "en", site_name: "The New York Times", author: "NYT",
      domain: "nytimes.com", image_url: images[:books],
      tags: [ "ia", "lectura", "atención", "cultura" ],
      created_days_ago: 0, status: "unread", favorite: false, ai_status: "processing"
    },
    {
      url: "https://www.newyorker.com/culture/the-weekend-essay/the-art-of-noticing",
      title: "The art of noticing",
      description: "On attention as a practice, and the small things that make a day feel lived.",
      summary: nil,
      key_points: [],
      category: nil, content_type: "article", reading_time: nil, difficulty: nil,
      sentiment: nil, language: nil, site_name: "The New Yorker", author: nil,
      domain: "newyorker.com", image_url: images[:library],
      tags: [],
      created_days_ago: 0, status: "unread", favorite: false, ai_status: "pending"
    }
  ]

  samples.each_with_index do |attrs, index|
    created = attrs.delete(:created_days_ago).days.ago
    tags = attrs.delete(:tags) || []
    link = user.links.find_or_initialize_by(canonical_url: UrlNormalizer.call(attrs[:url]))
    link.assign_attributes(attrs.merge(url: attrs[:url], canonical_url: UrlNormalizer.call(attrs[:url])))
    link.created_at = created
    link.updated_at = created
    link.ai_processed_at = created if link.ai_status == "completed"
    link.read_at = created if link.status == "reading"
    link.favicon_url = "https://www.google.com/s2/favicons?domain=#{link.domain}&sz=64"
    link.metadata = { "demo" => true }
    link.save!(validate: false)
    link.apply_tags!(tags) if tags.any?
  end

  unless user.queries.exists?
    user.queries.create!(
      question: "¿Qué ideas sobre atención y lectura he guardado?",
      answer: "Tienes varias piezas que conectan la atención con la lectura profunda. **Ursula K. Le Guin** plantea leer como una práctica de empatía activa [1], mientras que el artículo del **New York Times** advierte que resumir con IA puede ahorrarnos tiempo a costa de perder el roce con las ideas [2]. La idea común: la atención no es un recurso que se optimiza, sino una práctica que se cultiva.\n\n- Leer despacio entrena paciencia intelectual.\n- La IA funciona mejor como filtro que como sustituto.\n- Lo que guardas dibuja un mapa de tus preguntas recurrentes.",
      link_ids: user.links.where("title ILIKE ? OR title ILIKE ?", "%Le Guin%", "%quietly changing%").pluck(:id) + user.links.where("title ILIKE ?", "%Attention Is All%").pluck(:id)
    )
  end

  puts "Demo lista: #{user.links.count} enlaces, #{user.tags.count} etiquetas."
  puts "Entra con: #{user.email_address} / #{ENV.fetch("DEMO_PASSWORD", "alexandria123")}"
end
