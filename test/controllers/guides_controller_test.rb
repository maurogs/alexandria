require "test_helper"

class GuidesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
    @guide = @user.guides.create!(
      filename: "guia.html",
      content_type: "text/html",
      file_data: "<!doctype html><html><head><title>Guía de prueba</title></head><body><h1>Contenido</h1></body></html>",
      title: "Guía de prueba"
    )
  end

  test "renders the guides index" do
    get guides_path
    assert_response :success
    assert_select "h1", text: "Guías"
  end

  test "renders the guide viewer" do
    get guide_path(@guide)
    assert_response :success
    assert_select "iframe.guide-frame"
  end

  test "serves the guide preview inside a sandbox" do
    get preview_guide_path(@guide)
    assert_response :success
    assert_equal "text/html", response.media_type
    assert_includes response.body, "Contenido"
    assert_match(/sandbox/, response.headers["Content-Security-Policy"])
  end

  test "downloads the guide as an attachment" do
    get download_guide_path(@guide)
    assert_response :success
    assert_match(/attachment/, response.headers["Content-Disposition"])
  end

  test "creates a guide from an uploaded file" do
    file = Rack::Test::UploadedFile.new(
      StringIO.new("<!doctype html><title>Nueva</title><p>Hola</p>"),
      "text/html",
      original_filename: "nueva.html"
    )

    assert_difference -> { @user.guides.count }, 1 do
      post guides_path, params: { file: file }
    end

    assert_redirected_to guide_path(Guide.last)
  end

  test "deletes a guide" do
    assert_difference -> { @user.guides.count }, -1 do
      delete guide_path(@guide)
    end
    assert_redirected_to guides_path
  end
end
