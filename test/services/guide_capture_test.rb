require "test_helper"

class GuideCaptureTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "captures an HTML guide and extracts its title" do
    html = "<!doctype html><html><head><title>Guía de prueba</title></head><body><h1>Hola</h1></body></html>"

    assert_difference -> { @user.guides.count }, 1 do
      assert_enqueued_with(job: GuideEnrichmentJob) do
        result = GuideCapture.call(@user, data: html, filename: "guia.html", content_type: "text/html")
        assert result.success?
        assert_equal "Guía de prueba", result.guide.title
      end
    end
  end

  test "accepts .html files declared as octet-stream" do
    result = GuideCapture.call(@user, data: "<html><body>Hola</body></html>", filename: "notas.html", content_type: "application/octet-stream")
    assert result.success?
  end

  test "rejects files that are not HTML" do
    result = GuideCapture.call(@user, data: "PK\u0003\u0004binary", filename: "foto.png", content_type: "image/png")
    assert_not result.success?
    assert_match(/HTML/, result.error)
  end
end
