require "csv"

class ExportsController < ApplicationController
  def links
    links = current_user.links.includes(:tags).recent
    csv = CSV.generate(headers: true) do |rows|
      rows << %w[titulo url categoria tipo estado etiquetas resumen puntos_clave notas dominio autor fecha_publicacion guardado]
      links.each do |link|
        rows << [
          link.display_title, link.canonical_url, link.category, link.content_type,
          link.status, link.tags.map(&:name).join(", "), link.summary,
          Array(link.key_points).join(" | "), link.notes, link.domain, link.author,
          link.published_at&.iso8601, link.created_at.iso8601
        ]
      end
    end

    send_data csv, filename: "alexandria-enlaces-#{Date.current}.csv", type: "text/csv"
  end

  def bookmarks
    links = current_user.links.recent
    send_data bookmarks_html(links),
      filename: "alexandria-bookmarks-#{Date.current}.html",
      type: "text/html",
      disposition: "attachment"
  end

  private
    def bookmarks_html(links)
      items = links.map do |link|
        tags = link.tags.map(&:name).join(",")
        %(    <DT><A HREF="#{ERB::Util.html_escape(link.canonical_url)}" ADD_DATE="#{link.created_at.to_i}" TAGS="#{ERB::Util.html_escape(tags)}">#{ERB::Util.html_escape(link.display_title)}</A>)
      end.join("\n")

      <<~HTML
        <!DOCTYPE NETSCAPE-Bookmark-file-1>
        <META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
        <TITLE>Alexandria</TITLE>
        <H1>Alexandria</H1>
        <DL><p>
        #{items}
        </DL><p>
      HTML
    end
end
