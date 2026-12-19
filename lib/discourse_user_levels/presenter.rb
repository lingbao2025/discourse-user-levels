# frozen_string_literal: true

module ::DiscourseUserLevels
  module Presenter
    module_function

    # Compact badge payload attached to user/post serializers.
    def badge_for(level)
      return nil if level.nil?

      {
        level: level.level.to_i,
        title: level.title.to_s,
        color: level.color.presence || "#6b7280",
        icon: level.icon.presence || "star",
        icon_url: level.icon_url,
      }
    end

    def level_json(level)
      {
        id: level.id,
        level: level.level.to_i,
        title: level.title.to_s,
        min_exp: level.min_exp.to_i,
        color: level.color.presence || "#6b7280",
        icon: level.icon.presence || "star",
        icon_url: level.icon_url,
        icon_upload_id: level.icon_upload_id,
        description: level.description.to_s,
        enabled: level.enabled == true,
      }
    end

    def summary_for(user)
      return nil if user.blank? || user.id.blank?

      result = LevelResolver.resolve(user)
      {
        level: result.level&.level.to_i,
        title: result.level&.title.to_s,
        color: result.level&.color.presence || "#6b7280",
        icon: result.level&.icon.presence || "star",
        icon_url: result.level&.icon_url,
        exp: result.exp_total.to_i,
        # Progress towards the next level, so the user card can draw the
        # LVx -> LVx+1 bar without a second request.
        progress: result.progress.to_f,
        next_level: result.next_level&.level.to_i,
        next_min_exp: result.next_level&.min_exp.to_i,
        next_title: result.next_level&.title.to_s,
        next_color: result.next_level&.color.presence || "#6b7280",
        next_icon: result.next_level&.icon.presence || "star",
        next_icon_url: result.next_level&.icon_url,
        max_level: result.max_level == true,
      }
    rescue StandardError => e
      Rails.logger.warn("[user-levels] summary_for failed user=#{user&.id}: #{e.class}: #{e.message}")
      nil
    end

    def award_json(award)
      {
        id: award.id,
        source: award.source,
        points: award.points.to_i,
        description: award.description.to_s,
        granted_by_id: award.granted_by_id,
        created_at: award.created_at&.iso8601,
      }
    end

    # Full payload for the level center page.
    def summary(user)
      result = LevelResolver.resolve(user)
      levels = UserLevel.preload_icon_uploads(UserLevel.ordered_enabled.dup)

      {
        enabled: SiteSetting.user_levels_enabled,
        gamification_enabled: SiteSetting.discourse_gamification_enabled,
        exp_total: result.exp_total.to_i,
        current_level: result.level ? level_json(result.level) : nil,
        next_level: result.next_level ? level_json(result.next_level) : nil,
        progress: result.progress.to_f,
        max_level: result.max_level == true,
        levels: levels.map { |level| level_json(level) },
        recent_awards: UserLevelAward.for_user(user.id).map { |award| award_json(award) },
      }
    end
  end
end