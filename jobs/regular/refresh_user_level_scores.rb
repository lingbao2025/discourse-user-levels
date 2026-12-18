# frozen_string_literal: true

module ::Jobs
  # Refresh the default leaderboard scores for "today" after a manual score
  # event, so the level page reflects it within seconds.
  class RefreshUserLevelScores < ::Jobs::Base
    sidekiq_options retry: false
    cluster_concurrency 1

    def execute(args = {})
      return unless SiteSetting.user_levels_enabled
      return unless SiteSetting.discourse_gamification_enabled

      user_id = args[:user_id]
      return if user_id.blank?

      if DiscourseUserLevels::ScoreRefresher.throttled?(user_id)
        return
      end
      DiscourseUserLevels::ScoreRefresher.mark(user_id)

      leaderboard = DiscourseUserLevels::ScoreRefresher.leaderboard
      return if leaderboard.nil?

      DiscourseUserLevels::ScoreRefresher.refresh!(leaderboard)
    rescue StandardError => e
      Rails.logger.warn(
        "[user-levels] refresh scores failed: #{e.class}: #{e.message}",
      )
    end
  end
end
