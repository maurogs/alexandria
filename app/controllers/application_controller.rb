class ApplicationController < ActionController::Base
  include Authentication
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :nav_section

  private
    def nav_section
      controller_name
    end

    def enriched_link_from_params
      text = [ params[:url], params.dig(:link, :url), params[:text], params[:title] ].compact.join(" ")
      text[%r{https?://[^\s<>"']+}i] || text[/\A\s*([^\s<>"']+\.[^\s<>"']+)\s*\z/, 1]
    end
end
