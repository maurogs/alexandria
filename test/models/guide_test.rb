require "test_helper"

class GuideTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "stores an HTML guide and derives a title" do
    guide = @user.guides.create!(
      filename: "mi-guia.html",
      content_type: "text/html",
      file_data: "<!doctype html><title>Mi guía</title><h1>Hola</h1>",
      title: "Mi guía"
    )

    assert_equal "Mi guía", guide.display_title
    assert guide.html?
    assert_equal "HTML", guide.extension
  end

  test "rejects oversized guides" do
    guide = @user.guides.new(
      filename: "grande.html",
      content_type: "text/html",
      file_data: "x" * (Guide::MAX_BYTES + 1)
    )

    assert_not guide.valid?
    assert_includes guide.errors[:file_data].join, "límite"
  end

  test "searches by title and text" do
    guide = @user.guides.create!(
      filename: "subdominios.html",
      content_type: "text/html",
      file_data: "<title>Migrar subdominios</title><p>Cloudflare Tunnel y Coolify</p>",
      title: "Migrar subdominios",
      text_content: "Cloudflare Tunnel y Coolify"
    )

    assert_includes Guide.search("cloudflare"), guide
  end
end
