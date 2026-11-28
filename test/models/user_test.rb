require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "generates token and telegram pairing code on create" do
    user = User.create!(email_address: "nueva@example.com", password: "password123", password_confirmation: "password123")
    assert user.api_token.present?
    assert_match(/\A[A-Z0-9]{6}\z/, user.telegram_pairing_code)
  end
end
