class SetupController < ApplicationController
  allow_unauthenticated_access
  layout "auth"

  def new
    redirect_to root_path if User.exists?
    @user = User.new
  end

  def create
    redirect_to root_path and return if User.exists?

    @user = User.new(setup_params)
    if @user.save
      start_new_session_for(@user)
      redirect_to root_path, notice: "Bienvenido a tu biblioteca, #{@user.first_name}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def setup_params
      params.require(:user).permit(:name, :email_address, :password, :password_confirmation)
    end
end
