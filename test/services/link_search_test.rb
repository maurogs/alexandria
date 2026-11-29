require "test_helper"

class LinkSearchTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "ranks relevant links first" do
    guitar = @user.links.create!(url: "https://example.com/guitarra", title: "Guitarra y acordes")
    @user.links.create!(url: "https://example.com/otro", title: "Noticias de negocios")

    results = LinkSearch.call(@user, "que cosas de guitarra tengo")
    assert_equal guitar, results.first
  end

  test "returns an empty array when there is no match" do
    assert_empty LinkSearch.call(@user, "astronomía cuántica")
  end
end
