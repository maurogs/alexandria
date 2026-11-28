require "test_helper"

class SetupControllerTest < ActionDispatch::IntegrationTest
  setup do
    Session.delete_all
    User.delete_all
  end

  test "first run shows the setup form" do
    get setup_path
    assert_response :success
    assert_select "h1", text: /Crea tu biblioteca/
  end

  test "creates the only user and signs in" do
    assert_difference -> { User.count }, 1 do
      post setup_path, params: {
        user: {
          name: "Mauro",
          email_address: "mauro@example.com",
          password: "alexandria123",
          password_confirmation: "alexandria123"
        }
      }
    end

    assert_redirected_to root_path
    assert cookies[:session_id]
    assert_equal "Mauro", User.last.name
  end

  test "rejects invalid passwords" do
    assert_no_difference -> { User.count } do
      post setup_path, params: {
        user: { name: "Mauro", email_address: "mauro@example.com", password: "corta", password_confirmation: "corta" }
      }
    end
    assert_response :unprocessable_entity
  end

  test "cannot be used when a user already exists" do
    User.create!(name: "Uno", email_address: "uno@example.com", password: "password123", password_confirmation: "password123")
    post setup_path, params: { user: { email_address: "dos@example.com", password: "password123", password_confirmation: "password123" } }
    assert_redirected_to root_path
    assert_equal 1, User.count
  end
end
