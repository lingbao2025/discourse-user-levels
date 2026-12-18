# frozen_string_literal: true

module ::DiscourseUserLevels
  # Lightweight refresh after writing a score event so the level page reflects
  # new experience within seconds instead of waiting for the hourly job.
  module ScoreRefresher
    DEBOUNCE_SECONDS = 10

    module_function

    # Returns [leaderboard, since_date]. `since_date` is today in the site's
    # default timezone so events written with Date.today are picked up.
    def leaderboard
      ExpReader.default_leaderboard
    end

    def refresh!(leaderboard)
      ::DiscourseGamification::GamificationLeaderboardScore.calculate_scores(
        leaderboard,
        since_date: Date.today,
      )

      view = ::DiscourseGamification::LeaderboardCachedView.new(leaderboard)
      view.create if view.stale?
      view.refresh
    end

    def throttled?(user_id)
      return false unless defined?(::RateLimiter)

      rate = "#{DEBOUNCE_SECONDS}s"
      ::RateLimiter.new(nil, "user-levels-refresh-#{user_id}", 1, rate).performed?
    rescue StandardError
      false
    end

    def mark(user_id)
      return unless defined?(::RateLimiter)

      ::RateLimiter.new(nil, "user-levels-refresh-#{user_id}", 1, "#{DEBOUNCE_SECONDS}s").performed!
    rescue StandardError
      nil
    end
  end
end
