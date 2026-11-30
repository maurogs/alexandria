module ApplicationHelper
  def page_title(title = nil)
    base = "Alexandria"
    title.present? ? "#{title} · #{base}" : "#{base} — tu biblioteca personal"
  end

  def nav_section
    controller_name
  end

  def sidebar_counts
    @sidebar_counts ||= {
      all: current_user.links.active.count,
      unread: current_user.links.unread.count,
      favorites: current_user.links.favorites.active.count,
      archived: current_user.links.archived.count,
      tags: current_user.tags.count,
      media: current_user.media_items.in_gallery.count,
      guides: current_user.guides.count,
      memories: current_user.memories.active.count
    }
  end

  def sidebar_tags
    @sidebar_tags ||= current_user.tags.popular.limit(6)
  end

  def active_nav?(section)
    case section
    when :home then controller_name == "dashboard"
    when :library then controller_name == "links" && !%w[new edit].include?(action_name)
    when :inbox then controller_name == "links" && params[:status] == "unread"
    when :favorites then controller_name == "links" && params[:status] == "favorites"
    when :archive then controller_name == "links" && params[:status] == "archived"
    when :collections then controller_name == "collections"
    when :tags then controller_name == "tags"
    when :media then controller_name == "media_items"
    when :guides then controller_name == "guides"
    when :memories then controller_name == "memories"
    when :imports then controller_name == "imports"
    when :ask then controller_name == "ask"
    when :settings then controller_name == "settings"
    end
  end

  def nav_class(section)
    classes = [ "nav-link" ]
    classes << "is-active" if active_nav?(section)
    classes.join(" ")
  end

  def greeting
    hour = Time.zone.now.hour
    if hour < 6
      "Buenas noches"
    elsif hour < 13
      "Buenos días"
    elsif hour < 20
      "Buenas tardes"
    else
      "Buenas noches"
    end
  end

  def short_date(time)
    return "" if time.blank?
    time.in_time_zone.strftime("%-d %b")
  end

  def long_date(time = Time.current)
    I18n.l(time.to_date, format: :long)
  end

  def relative_saved(time)
    return "" if time.blank?
    days = (Time.current.to_date - time.to_date).to_i
    case days
    when 0 then "hoy"
    when 1 then "ayer"
    when 2..6 then "hace #{days} días"
    when 7..13 then "hace una semana"
    else short_date(time)
    end
  end

  def domain_initial(link)
    (link.domain.presence || "?").first.upcase
  end

  def safe_markdown(text)
    return "".html_safe if text.blank?

    escaped = ERB::Util.html_escape(text.to_s)
    escaped = escaped.gsub(/\*\*(.+?)\*\*/m, "<strong>\\1</strong>")
    escaped = escaped.gsub(/\*(.+?)\*/m, "<em>\\1</em>")
    escaped = escaped.gsub(/`(.+?)`/m, "<code>\\1</code>")

    blocks = escaped.split(/\n{2,}/).map do |block|
      lines = block.split("\n")
      if lines.all? { |line| line.strip.start_with?("- ", "* ") }
        "<ul>#{lines.map { |line| "<li>#{line.strip.sub(/\A[-*]\s+/, '')}</li>" }.join}</ul>"
      else
        "<p>#{lines.join("<br>")}</p>"
      end
    end

    sanitize(blocks.join, tags: %w[p br strong em ul ol li code a], attributes: %w[href target rel])
  end

  def ai_status_label(link)
    case link.ai_status
    when "pending" then "En cola"
    when "processing" then "Analizando"
    when "completed" then "Clasificado con IA"
    when "failed" then "Error de IA"
    when "skipped" then "Sin IA"
    end
  end

  def library_subtitle(status)
    case status
    when "unread" then "Lo que has guardado y aún no has tenido tiempo de leer. Empieza por lo que más te llame."
    when "favorites" then "Las piezas que te han marcado. Tu selección personal dentro de la biblioteca."
    when "archived" then "Lo que ya cumplió su función, guardado por si vuelve a hacer falta."
    else "Artículos, vídeos, posts y papers. Todo lo interesante que has ido encontrando, en un solo lugar."
    end
  end

  def reading_time_text(link)
    minutes = link.reading_minutes
    minutes.present? ? "#{minutes} min" : "—"
  end

  def filter_url(overrides = {})
    overrides = overrides.symbolize_keys
    query = request.query_parameters.symbolize_keys
    query.delete(:page) unless overrides.key?(:page)
    query.merge!(overrides)
    query.compact!
    library_path(query)
  end
end
