class CollectionsController < ApplicationController
  def index
    @categories = current_user.links.active.where.not(category: nil).group(:category).count.sort_by { |_, count| -count }
    @total = current_user.links.active.count
    @types = current_user.links.active.group(:content_type).count.sort_by { |_, count| -count }
    @domains = current_user.links.active.where.not(domain: nil).group(:domain).count.sort_by { |_, count| -count }.first(12)
    @without_category = current_user.links.active.where(category: nil).count
  end
end
