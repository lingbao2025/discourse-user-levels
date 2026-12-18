# frozen_string_literal: true

module DiscourseUserLevels
  class ApiController < ::ApplicationController
    requires_plugin DiscourseUserLevels::PLUGIN_NAME

    before_action :ensure_logged_in

    def summary
      render json: DiscourseUserLevels::Presenter.summary(current_user)
    end
  end
end
