# frozen_string_literal: true

module ::DiscourseUserLevels
  # Reads total experience for a user from discourse-gamification's default
  # leaderboard (all_time). Returns 0 when gamification is disabled or tables
  # are not ready, never raises.
  module ExpReader
    module_function

    def total_for(user)
      return 0 if user.blank?
      return 0 unless SiteSetting.discourse_gamification_enabled
      return 0 unless defined?(::DiscourseGamification::GamificationLeaderboard)
      return 0 unless defined?(::DiscourseGamification::GamificationLeaderboardScore)

      leaderboard = default_leaderboard
      return 0 if leaderboard.nil?

      ::DiscourseGamification::GamificationLeaderboardScore
        .where(leaderboard_id: leaderboard.id, user_id: user.id)
        .sum(:score)
        .to_i
    rescue StandardError => e
      Rails.logger.warn(
        "[user-levels] read exp failed user=#{user&.id}: #{e.class}: #{e.message}",
      )
      0
    end

    def scoring_enabled?
      SiteSetting.discourse_gamification_enabled &&
        defined?(::DiscourseGamification::GamificationScoreEvent).present?
    end

    def default_leaderboard
      @default_leaderboard ||= ::DiscourseGamification::GamificationLeaderboard.order(:id).first
    end

    def reset_cache!
      @default_leaderboard = nil
    end
  end
end
