# frozen_string_literal: true

module ::DiscourseUserLevels
  # Computes the current level for a user. Levels only go up: the highest level
  # ever reached is stored in user_level_states and never lowered, even when
  # gamification scores drop (deleted posts, negative events).
  module LevelResolver
    Result = Struct.new(
      :exp_total,
      :level,
      :next_level,
      :progress,
      :max_level,
      keyword_init: true,
    )

    module_function

    def resolve(user)
      exp = ExpReader.total_for(user)
      levels = UserLevel.ordered_enabled
      return empty_result(exp) if levels.empty?

      computed = levels.select { |level| level.min_exp <= exp }.last || levels.first

      state = nil
      if user&.id
        state = UserLevelState.for_user(user.id)
        if computed.level > state.highest_level
          state = UserLevelState.upgrade!(user.id, computed.level, computed.id)
        end
      end

      shown_number = state ? [state.highest_level, computed.level].max : computed.level
      shown = levels.find { |level| level.level == shown_number } || computed

      next_level = levels.find { |level| level.min_exp > shown.min_exp }

      progress =
        if next_level
          floor = shown.min_exp
          ceiling = next_level.min_exp
          span = ceiling - floor
          pct = span.positive? ? ((exp - floor).to_f / span * 100.0) : 100.0
          pct.clamp(0.0, 100.0).round(1)
        else
          100.0
        end

      Result.new(
        exp_total: exp,
        level: shown,
        next_level: next_level,
        progress: progress,
        max_level: next_level.nil?,
      )
    end

    def empty_result(exp)
      Result.new(exp_total: exp, level: nil, next_level: nil, progress: 0.0, max_level: true)
    end
  end
end
