class QueriesController < ApplicationController
  def show
    @query = current_user.queries.find(params[:id])
    ids = Array(@query.link_ids)
    @sources = current_user.links.where(id: ids).index_by(&:id).values_at(*ids).compact
  end
end
