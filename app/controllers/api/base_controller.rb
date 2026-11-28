class Api::BaseController < ActionController::API
  include ActionController::HttpAuthentication::Token::ControllerMethods
  skip_before_action :verify_authenticity_token, raise: false

  before_action :authenticate_api_user!

  private
    def authenticate_api_user!
      token = request.headers["Authorization"].to_s.sub(/\ABearer\s+/i, "").presence || params[:token].presence
      @current_user = User.find_by(api_token: token) if token.present?
      render json: { error: "Token no válido" }, status: :unauthorized if @current_user.nil?
    end

    def current_user
      @current_user
    end
end
