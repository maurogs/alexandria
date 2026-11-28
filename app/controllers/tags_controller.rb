class TagsController < ApplicationController
  before_action :set_tag, only: %i[show update destroy]

  def index
    @tags = current_user.tags.popular
    @untagged_count = current_user.links.left_joins(:taggings).where(taggings: { id: nil }).count
  end

  def show
    redirect_to library_path(tag: @tag.slug)
  end

  def update
    if @tag.update(tag_params)
      redirect_to tags_path, notice: "Etiqueta actualizada."
    else
      redirect_to tags_path, alert: @tag.errors.full_messages.to_sentence
    end
  end

  def destroy
    @tag.destroy
    redirect_to tags_path, notice: "Etiqueta eliminada."
  end

  private
    def set_tag
      @tag = current_user.tags.find(params[:id])
    end

    def tag_params
      params.require(:tag).permit(:name, :color)
    end
end
