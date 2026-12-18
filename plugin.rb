# frozen_string_literal: true

# name: discourse-user-levels
# about: User levels and titles driven by discourse-gamification experience points.
# version: 0.3.2
# authors: 灵宝仙君
# url: https://www.hanfuit.com
# required_version: 3.4.0

enabled_site_setting :user_levels_enabled

register_asset "stylesheets/common/user-levels.scss"

%w[
  medal
  crown
  award
  trophy
  star
  fire
  gift
  tag
  image
  upload
  chevron-up
  chevron-down
  arrows-rotate
  circle-check
  xmark
  plus
  trash-can
  user
  users
  list
  clock-rotate-left
].each { |icon| register_svg_icon icon }

module ::DiscourseUserLevels
  PLUGIN_NAME = "discourse-user-levels"

  # Uploads for level icons keep their original format (PNG stays PNG, SVG is
  # sanitised by UploadCreator) instead of being transcoded to JPEG.
  ICON_UPLOAD_TYPE = "user_level_icon"
end

require_relative "lib/discourse_user_levels/exp_reader"
require_relative "lib/discourse_user_levels/exp_service"
require_relative "lib/discourse_user_levels/level_resolver"
require_relative "lib/discourse_user_levels/score_refresher"
require_relative "lib/discourse_user_levels/presenter"
require_relative "lib/discourse_user_levels/poster_icons"

after_initialize do
  require_relative "app/models/user_level"
  require_relative "app/models/user_level_state"
  require_relative "app/models/user_level_award"
  require_relative "app/controllers/discourse_user_levels/pages_controller"
  require_relative "app/controllers/discourse_user_levels/api_controller"
  require_relative "app/controllers/discourse_user_levels/admin_controller"
  require_relative "jobs/regular/refresh_user_level_scores"

  UserLevel.reset_cache!

  # Custom icons must not be transcoded or cropped by UploadCreator.
  reloadable_patch do |_plugin|
    unless UploadCreator::ADMIN_ASSET_TYPES.include?(DiscourseUserLevels::ICON_UPLOAD_TYPE)
      UploadCreator::ADMIN_ASSET_TYPES << DiscourseUserLevels::ICON_UPLOAD_TYPE
    end
  end

  # Custom icons are referenced by user_levels rows instead of posts, so tell the
  # orphan-upload cleanup to leave them alone.
  Upload.add_in_use_callback do |upload|
    UserLevel.exists?(icon_upload_id: upload.id)
  end

  # route: /admin/plugins/discourse-user-levels
  add_admin_route(
    "user_levels.admin.title",
    "discourse-user-levels",
    {
      use_new_show_route: true,
    },
  )

  Discourse::Application.routes.append do
    get "/user-levels" => "discourse_user_levels/pages#show", format: false

    scope module: "discourse_user_levels", path: "/user-levels", defaults: { format: :json } do
      get "/api/summary" => "api#summary"
    end

    scope "/admin/plugins/discourse-user-levels", constraints: AdminConstraint.new do
      get "/" => "admin/plugins#index", format: false
      get "/manage" => "admin/plugins#index", format: false
      get "/user-levels-manage" => "admin/plugins#index", format: false
      get "/data" => "discourse_user_levels/admin#data"

      post "/levels" => "discourse_user_levels/admin#create_level"
      put "/levels/:id" => "discourse_user_levels/admin#update_level"
      delete "/levels/:id" => "discourse_user_levels/admin#destroy_level"
      post "/levels/:id/move" => "discourse_user_levels/admin#move_level"

      post "/award" => "discourse_user_levels/admin#award"
    end
  end

  # Check-in experience. Daily check-in and make-up both emit this event with
  # the checked-in date. The award reference is keyed by (user, date), so a
  # day can only ever grant experience once, and make-up grants exactly the
  # experience that day would have earned.
  on(:checkin_rewards_checked_in) do |payload|
    next unless SiteSetting.user_levels_enabled

    user = payload[:user]
    date = payload[:date]
    next if user.blank? || date.blank?

    points = SiteSetting.user_levels_checkin_exp.to_i
    next if points <= 0

    DiscourseUserLevels::ExpService.grant(
      user_id: user.id,
      points: points,
      source: "checkin",
      reference: "checkin:#{user.id}:#{date.iso8601}",
      description: "每日签到",
    )
  end

  # Level badge on user payloads (profile, card, embedded in posts).
  # UserSerializer subclasses UserCardSerializer, so registering on :user_card
  # covers both /u/:username.json and /u/:username/card.json.
  include_condition = -> { SiteSetting.user_levels_enabled && object&.id.present? }

  add_to_serializer(:user, :user_level, include_condition: include_condition) do
    DiscourseUserLevels::Presenter.summary_for(object)
  end

  add_to_serializer(:user_card, :user_level, include_condition: include_condition) do
    DiscourseUserLevels::Presenter.summary_for(object)
  end

  # Same badge on the post author object for list views.
  add_to_serializer(
    :post,
    :user_level,
    include_condition: -> { SiteSetting.user_levels_enabled },
  ) { object.user ? DiscourseUserLevels::Presenter.summary_for(object.user) : nil }
end