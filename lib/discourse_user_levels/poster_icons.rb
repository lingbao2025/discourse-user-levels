# frozen_string_literal: true

module ::DiscourseUserLevels
  # Definitions for the `poster-name-icons` transformer: renders the poster's
  # level badge next to their username.
  module PosterIcons
    module_function

    def definitions_for(post)
      return [] unless SiteSetting.user_levels_enabled
      return [] unless SiteSetting.user_levels_display_in_posts

      user = post&.user
      return [] if user.blank?

      summary = Presenter.summary_for(user)
      return [] if summary.blank? || summary[:level].to_i <= 0

      [
        {
          icon: summary[:icon].presence || "star",
          text: "LV#{summary[:level]} · #{summary[:title]}",
          className: "user-level-poster-badge",
          title: summary[:title],
        },
      ]
    rescue StandardError => e
      Rails.logger.warn("[user-levels] poster icon failed: #{e.class}: #{e.message}")
      []
    end
  end
end
