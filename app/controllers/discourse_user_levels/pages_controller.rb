# frozen_string_literal: true

module DiscourseUserLevels
  class PagesController < ::ApplicationController
    requires_plugin DiscourseUserLevels::PLUGIN_NAME

    # The page itself is a client-side Ember route; login is enforced by the
    # route and by the JSON API, so anonymous visitors get the app shell and are
    # redirected to /login on the client instead of a server-side 403 page.
    skip_before_action :check_xhr, only: :show

    def show
      render "default/empty"
    end
  end
end
