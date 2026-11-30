require "net/http"
require "json"

# Resolves a written address to coordinates with Nominatim (OpenStreetMap).
class GeocodeMemoryJob < ApplicationJob
  queue_as :default

  def perform(memory_id)
    memory = Memory.find_by(id: memory_id)
    return if memory.nil? || memory.address.blank? || memory.has_location?

    uri = URI("https://nominatim.openstreetmap.org/search")
    uri.query = URI.encode_www_form(q: [ memory.location_name, memory.address ].compact_blank.join(", "), format: "json", limit: 1)

    request = Net::HTTP::Get.new(uri)
    request["User-Agent"] = "Alexandria/1.0 (personal library; #{AppUrl.path('/')})"
    request["Accept"] = "application/json"

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 8
    http.read_timeout = 15
    response = http.request(request)
    return unless response.is_a?(Net::HTTPSuccess)

    result = Array(JSON.parse(response.body)).first
    return if result.nil?

    memory.update_columns(
      latitude: result["lat"].to_f,
      longitude: result["lon"].to_f,
      metadata: memory.metadata.merge("geocoded_at" => Time.current.iso8601, "geocoder" => "nominatim")
    )
  rescue StandardError => e
    Rails.logger.warn("GeocodeMemoryJob failed for ##{memory_id}: #{e.class} #{e.message}")
  end
end
