class DashboardController < ApplicationController
  def index
    @links = current_user.links
    @recent = @links.active.recent.limit(6)
    @in_progress = @links.reading.recent.limit(3)
    @favorites = @links.favorites.active.where.not(id: @recent.select(:id)).recent.limit(3)
    @total = @links.active.count
    @unread_count = @links.unread.count
    @favorite_count = @links.favorites.active.count
    @archived_count = @links.archived.count
    @ai_count = @links.with_ai.count
    @this_week = @links.where(created_at: 7.days.ago..).count
    @needs_ai = @links.where(ai_status: %w[pending failed]).count
    @categories = @links.active.where.not(category: nil).group(:category).order("count_all DESC").count
    @tags = current_user.tags.popular.limit(12)
    @top_domains = @links.active.where.not(domain: nil).group(:domain).order("count_all DESC").limit(5).count
    @weekly = (0..6).map { |days_ago| [ days_ago.days.ago.to_date, @links.where(created_at: days_ago.days.ago.beginning_of_day..days_ago.days.ago.end_of_day).count ] }.reverse
    @ai_configured = current_user.deepseek_configured?
    @random_pick = @links.active.unread.order(Arel.sql("RANDOM()")).first
    @upcoming_memories = current_user.memories.upcoming.limit(3)
    @recent_guides = current_user.guides.recent.limit(3)
  end
end
