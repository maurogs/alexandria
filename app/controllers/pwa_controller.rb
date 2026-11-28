class PwaController < ApplicationController
  allow_unauthenticated_access
  skip_before_action :verify_authenticity_token
  layout false

  def manifest
    render json: manifest_payload, content_type: "application/manifest+json"
  end

  def service_worker
    render :service_worker, formats: [ :js ], layout: false, content_type: "text/javascript"
  end

  def offline
    render :offline, layout: false
  end

  private
    def manifest_payload
      {
        name: "Alexandria — tu biblioteca",
        short_name: "Alexandria",
        description: "Guarda, clasifica y redescubre los enlaces que te importan.",
        start_url: "/",
        scope: "/",
        display: "standalone",
        orientation: "portrait-primary",
        background_color: "#FBF7EF",
        theme_color: "#1C1917",
        lang: "es",
        categories: [ "productivity", "education", "news" ],
        icons: [
          { src: "/icons/icon-192.png", sizes: "192x192", type: "image/png", purpose: "any" },
          { src: "/icons/icon-512.png", sizes: "512x512", type: "image/png", purpose: "any" },
          { src: "/icons/icon-maskable-512.png", sizes: "512x512", type: "image/png", purpose: "maskable" },
          { src: "/icon.svg", sizes: "any", type: "image/svg+xml", purpose: "any" }
        ],
        share_target: {
          action: "/quick_add",
          method: "GET",
          enctype: "application/x-www-form-urlencoded",
          params: { title: "title", text: "text", url: "url" }
        },
        shortcuts: [
          { name: "Guardar enlace", short_name: "Guardar", url: "/quick_add", icons: [ { src: "/icons/icon-192.png", sizes: "192x192" } ] },
          { name: "Preguntar a la biblioteca", short_name: "Preguntar", url: "/ask", icons: [ { src: "/icons/icon-192.png", sizes: "192x192" } ] }
        ]
      }
    end
end
