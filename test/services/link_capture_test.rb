require "test_helper"

class LinkCaptureTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "creates a link and enqueues enrichment" do
    assert_difference -> { @user.links.count }, 1 do
      assert_enqueued_with(job: LinkEnrichmentJob) do
        result = LinkCapture.call(@user, url: "https://example.com/nuevo", tags: [ "prueba" ])
        assert result.success?
        assert result.created
      end
    end

    link = @user.links.order(:id).last
    assert_equal [ "prueba" ], link.tags.pluck(:name)
  end

  test "returns existing link without enqueuing another job" do
    existing = @user.links.create!(url: "https://example.com/repetido")

    assert_no_difference -> { @user.links.count } do
      assert_no_enqueued_jobs only: LinkEnrichmentJob do
        result = LinkCapture.call(@user, url: "https://example.com/repetido?utm_source=email")
        assert result.success?
        assert_not result.created
        assert_equal existing, result.link
      end
    end
  end

  test "reports an error for blank input" do
    result = LinkCapture.call(@user, url: " ")
    assert_not result.success?
    assert_match(/URL/i, result.error)
  end
end
