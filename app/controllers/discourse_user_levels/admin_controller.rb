# frozen_string_literal: true

module DiscourseUserLevels
  class AdminController < ::Admin::AdminController
    requires_plugin DiscourseUserLevels::PLUGIN_NAME

    # ------------------------------------------------------------ overview

    def data
      UserLevel.reset_cache!
      levels = UserLevel.preload_icon_uploads(UserLevel.ordered.to_a)

      render json: {
               levels: levels.map { |level| DiscourseUserLevels::Presenter.level_json(level) },
               settings: {
                 user_levels_enabled: SiteSetting.user_levels_enabled,
                 user_levels_checkin_exp: SiteSetting.user_levels_checkin_exp,
                 user_levels_display_in_posts: SiteSetting.user_levels_display_in_posts,
                 discourse_gamification_enabled: SiteSetting.discourse_gamification_enabled,
               },
               stats: {
                 levels: levels.size,
                 users_with_state: UserLevelState.count,
                 awards: UserLevelAward.count,
                 exp_total: UserLevelAward.sum(:points),
               },
             }
    end

    # ------------------------------------------------------------ levels

    def create_level
      attrs = level_params

      if attrs.key?(:icon_upload_id)
        upload, error = resolve_icon_upload(attrs[:icon_upload_id])
        return render_json_error(error, status: 422) if error
        attrs[:icon_upload_id] = upload&.id
      end

      level = UserLevel.new(attrs.merge(level_number_from_params))

      if save_with_validation(level)
        render json: { level: DiscourseUserLevels::Presenter.level_json(level) }
      end
    end

    def update_level
      level = find_level
      attrs = level_params

      if attrs.key?(:icon_upload_id)
        upload, error = resolve_icon_upload(attrs[:icon_upload_id])
        return render_json_error(error, status: 422) if error
        attrs[:icon_upload_id] = upload&.id
      end

      level.assign_attributes(attrs)

      if save_with_validation(level)
        render json: { level: DiscourseUserLevels::Presenter.level_json(level) }
      end
    end

    def destroy_level
      level = find_level

      if UserLevel.count <= 1
        return render_json_error(I18n.t("user_levels.errors.at_least_one_level"), status: 422)
      end

      level.destroy!
      UserLevel.reset_cache!
      render json: success_json
    end

    def move_level
      level = find_level
      direction = params[:direction].to_s

      ordered = UserLevel.ordered.to_a
      index = ordered.index { |item| item.id == level.id }
      return render_json_error(I18n.t("user_levels.errors.move_failed"), status: 422) if index.nil?

      swap_index = direction == "up" ? index - 1 : index + 1
      if swap_index.negative? || swap_index >= ordered.size
        return render_json_error(I18n.t("user_levels.errors.move_failed"), status: 422)
      end

      UserLevel.transaction do
        a = ordered[index]
        b = ordered[swap_index]
        a_min, b_min = a.min_exp, b.min_exp
        a_number, b_number = a.level, b.level
        # Swap thresholds and level numbers so the visible order changes.
        a.update_columns(min_exp: b_min, level: b_number)
        b.update_columns(min_exp: a_min, level: a_number)
      end

      UserLevel.reset_cache!
      render json: success_json
    end

    # ------------------------------------------------------------ manual award

    def award
      user = ::User.find_by(username: params[:username].to_s.strip)
      if user.blank?
        return render_json_error(I18n.t("user_levels.errors.user_not_found"), status: 422)
      end

      points = params[:points].to_i
      if points <= 0
        return render_json_error(I18n.t("user_levels.errors.invalid_points"), status: 422)
      end

      note = params[:note].to_s.strip.presence || I18n.t("user_levels.admin.manual_award")

      award =
        DiscourseUserLevels::ExpService.grant(
          user_id: user.id,
          points: points,
          source: "admin",
          reference: "admin:#{SecureRandom.uuid}",
          description: note,
          granted_by_id: current_user.id,
        )

      if award.nil?
        return(
          render_json_error(
            I18n.t("user_levels.errors.gamification_disabled"),
            status: 422,
          )
        )
      end

      summary = DiscourseUserLevels::Presenter.summary(user)

      render json: success_json.merge(
               message:
                 I18n.t(
                   "user_levels.admin.awarded",
                   username: user.username,
                   points: points,
                 ),
               summary: summary,
             )
    end

    private

    def find_level
      level = UserLevel.find_by(id: params[:id])
      raise Discourse::NotFound if level.blank?
      level
    end

    def level_params
      params
        .permit(:title, :min_exp, :color, :icon, :description, :enabled, :icon_upload_id)
        .to_h
        .symbolize_keys
    end

    def level_number_from_params
      { level: params[:level].to_i }
    end

    # Returns [upload_or_nil, error_message]. An empty value detaches the custom
    # icon and falls back to the built-in icon name.
    def resolve_icon_upload(raw)
      id = raw.to_s.strip
      return [nil, nil] if id.empty? || id == "0"

      upload = ::Upload.find_by(id: id.to_i)
      return [nil, I18n.t("user_levels.errors.upload_not_found")] if upload.nil?

      unless UserLevel.icon_upload_valid?(upload)
        return [nil, I18n.t("user_levels.errors.upload_type_invalid")]
      end

      [upload, nil]
    end

    # Saves the record then validates the whole level sequence; rolls back and
    # renders the error when the sequence is invalid.
    def save_with_validation(level)
      errors = []

      UserLevel.transaction do
        unless level.save
          errors = level.errors.full_messages
          raise ActiveRecord::Rollback
        end

        UserLevel.reset_cache!
        sequence_errors = UserLevel.collect_validation_errors(UserLevel.ordered.to_a)
        if sequence_errors.present?
          errors = sequence_errors
          raise ActiveRecord::Rollback
        end
      end

      if errors.present?
        render_json_error(errors.join("，"), status: 422)
        return false
      end

      UserLevel.reset_cache!
      true
    end
  end
end