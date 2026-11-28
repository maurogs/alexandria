require "test_helper"

class AiClassifierTest < ActiveSupport::TestCase
  FakeClient = Struct.new(:response) do
    def configured? = true
    def json(*, **) = response
  end

  setup do
    @user = users(:one)
    @link = @user.links.create!(
      url: "https://example.com/ia",
      title: "Cómo funcionan los agentes",
      description: "Una introducción práctica",
      content: "Los agentes combinan memoria, herramientas y planificación para resolver tareas."
    )
  end

  test "applies structured metadata returned by the model" do
    response = DeepSeekClient::Response.new(
      content: {
        "summary" => "Una guía práctica sobre agentes autónomos.",
        "key_points" => [ "Memoria", "Herramientas", "Planificación" ],
        "category" => "Inteligencia artificial",
        "tags" => [ "agentes", "IA" ],
        "content_type" => "article",
        "reading_time_minutes" => 4,
        "difficulty" => "intermedio",
        "sentiment" => "positivo",
        "language" => "es"
      },
      tokens: 123,
      model: "deepseek-chat"
    )

    Ai::Classifier.new(@link, client: FakeClient.new(response)).call

    @link.reload
    assert_equal "completed", @link.ai_status
    assert_equal "Una guía práctica sobre agentes autónomos.", @link.summary
    assert_equal "Inteligencia artificial", @link.category
    assert_equal %w[agentes ia], @link.tags.order(:name).pluck(:name)
    assert_equal 3, @link.key_points.size
    assert_equal 123, @link.metadata["ai_tokens"]
  end

  test "falls back to Otros for unknown categories" do
    response = DeepSeekClient::Response.new(
      content: { "summary" => "Resumen", "category" => "Categoría inventada", "tags" => [ "uno" ], "content_type" => "article" },
      tokens: 10, model: "deepseek-chat"
    )

    Ai::Classifier.new(@link, client: FakeClient.new(response)).call

    assert_equal "Otros", @link.reload.category
  end
end
