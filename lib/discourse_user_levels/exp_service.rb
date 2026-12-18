# frozen_string_literal: true

module ::DiscourseUserLevels
  # Grants experience points through discourse-gamification with idempotency
  # and an audit trail (user_level_awards).
  module ExpService
    module_function

    # Returns the UserLevelAward, or nil when nothing was granted.
    def grant(user_id:, points:, source:, reference:, description:, granted_by_id: nil)
      points = points.to_i
      return nil if points <= 0
      return nil if user_id.blank? || reference.blank? || source.blank?
      return nil unless ExpReader.scoring_enabled?

      award =
        begin
          UserLevelAward.create!(
            user_id: user_id,
            source: source,
            reference: reference,
            points: points,
            description: description.to_s.presence,
            granted_by_id: granted_by_id,
          )
        rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
          existing = UserLevelAward.find_by(user_id: user_id, reference: reference)
          return existing
        end

      begin
        event =
          ::DiscourseGamification::GamificationScoreEvent.create!(
            user_id: user_id,
            date: Date.today,
            points: points,
            description: description.to_s,
          )
        award.update_column(:gamification_score_event_id, event.id)
      rescue StandardError => e
        Rails.logger.warn(
          "[user-levels] score event write failed user=#{user_id} ref=#{reference}: #{e.class}: #{e.message}",
        )
        # Keep the award row; the reference blocks a retry of the same input,
        # so clean it up to let the caller retry.
        award.destroy!
        return nil
      end

      Jobs.enqueue(:refresh_user_level_scores, user_id: user_id)
      award
    end
  end
end
