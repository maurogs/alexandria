require "test_helper"

class LinkTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
  end

  test "assigns canonical url and domain on create" do
    link = @user.links.create!(url: "https://www.example.com/a?utm_source=news")
    assert_equal "https://www.example.com/a", link.canonical_url
    assert_equal "example.com", link.domain
  end

  test "rejects non-http urls" do
    link = @user.links.new(url: "ftp://example.com/file")
    assert_not link.valid?
    assert_includes link.errors[:url].join, "http"
  end

  test "canonical url is unique per user" do
    @user.links.create!(url: "https://example.com/uno")
    duplicate = @user.links.new(url: "https://example.com/uno?utm_source=x")
    assert_not duplicate.valid?
    assert duplicate.errors[:canonical_url].any?
  end

  test "search finds links by tag name" do
    link = @user.links.create!(url: "https://example.com/atencion", title: "Atención plena")
    link.apply_tags!([ "lectura profunda" ])
    assert_includes Link.search("lectura profunda"), link
  end

  test "default filter excludes archived links" do
    active = @user.links.create!(url: "https://example.com/activo")
    archived = @user.links.create!(url: "https://example.com/archivado")
    archived.archive!

    results = Link.filtered({})
    assert_includes results, active
    assert_not_includes results, archived
    assert_includes Link.filtered({ status: "archived" }), archived
  end

  test "mark read sets reading status" do
    link = @user.links.create!(url: "https://example.com/leer")
    link.mark_read!
    assert_equal "reading", link.status
    assert_not_nil link.read_at
  end

  test "tags are normalized and deduplicated" do
    link = @user.links.create!(url: "https://example.com/tags")
    link.apply_tags!([ "Ruby", "ruby", "Rails", "" ])
    assert_equal %w[rails ruby], link.tags.order(:name).pluck(:name)
  end
end
