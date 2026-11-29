require "test_helper"

class LinkImporterTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "creates links from content and applies tags" do
    assert_difference -> { @user.links.count }, 2 do
      result = LinkImporter.call(@user, content: "https://example.com/uno https://example.com/dos", tags: [ "slack" ])
      assert_equal 2, result.created.size
      assert_equal 0, result.duplicates
    end

    assert_equal 2, @user.links.joins(:tags).where(tags: { slug: "slack" }).count
  end

  test "merges tags into existing links instead of duplicating" do
    existing = @user.links.create!(url: "https://example.com/existe")
    existing.apply_tags!([ "lectura" ])

    assert_no_difference -> { @user.links.count } do
      result = LinkImporter.call(@user, content: "https://example.com/existe?utm_source=slack", tags: [ "slack" ])
      assert_equal 1, result.duplicates
    end

    assert_equal %w[lectura slack], existing.reload.tags.order(:name).pluck(:name)
  end

  test "imports bookmark titles and per-link tags" do
    content = '<a href="https://example.com/bookmark" tags="rails, lectura">Un buen título</a>'
    result = LinkImporter.call(@user, content: content, tags: [ "bookmarks" ])
    link = result.created.first
    assert_equal "Un buen título", link.title
    assert_equal %w[bookmarks lectura rails], link.tags.order(:name).pluck(:name)
  end

  test "keeps the file order when listing newest first" do
    result = LinkImporter.call(@user, content: "https://example.com/primero\nhttps://example.com/segundo")
    assert_equal 2, result.created.size

    ordered = @user.links.order(created_at: :desc).limit(2).pluck(:canonical_url)
    assert_equal [ "https://example.com/primero", "https://example.com/segundo" ], ordered
  end

  test "can reorder existing links to match a file" do
    first = @user.links.create!(url: "https://example.com/primero")
    second = @user.links.create!(url: "https://example.com/segundo")

    result = LinkImporter.call(
      @user,
      content: "https://example.com/segundo\nhttps://example.com/primero",
      reorder: true
    )

    assert_equal 2, result.duplicates
    assert_equal 2, result.reordered
    ordered = @user.links.order(created_at: :desc).limit(2).pluck(:id)
    assert_equal [ second.id, first.id ], ordered
  end

  test "ignores non-importable content" do
    result = LinkImporter.call(@user, content: "nada que importar")
    assert_equal 0, result.found
  end
end
