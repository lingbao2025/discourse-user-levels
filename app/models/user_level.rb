# frozen_string_literal: true

class UserLevel < ActiveRecord::Base
  self.table_name = "user_levels"

  belongs_to :icon_upload, class_name: "Upload", optional: true

  validates :level, presence: true, uniqueness: true
  validates :title, presence: true, length: { maximum: 64 }
  validates :min_exp, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :color, format: { with: /\A#[0-9a-fA-F]{6}\z/ }, allow_blank: true
  validates :icon, length: { maximum: 64 }
  validates :description, length: { maximum: 500 }

  scope :ordered, -> { order(:min_exp, :level) }
  scope :enabled, -> { where(enabled: true) }

  ICON_EXTENSIONS = %w[png svg webp jpg jpeg gif].freeze

  def self.ordered_enabled
    @ordered_enabled ||= enabled.ordered.to_a
  end

  def self.reset_cache!
    @ordered_enabled = nil
  end

  # URL of an uploaded custom icon, or nil when the level uses a built-in
  # Font Awesome icon name. Lists preload their uploads (see
  # preload_icon_uploads) so this never queries per row.
  def icon_url
    upload = icon_upload
    return nil if upload.nil?
    return nil if upload.url.blank?

    UrlHelper.absolute(upload.url)
  rescue StandardError
    nil
  end

  # Loads every referenced icon upload in one query and attaches it to the
  # level objects, so rendering a list stays at a constant number of queries.
  def self.preload_icon_uploads(levels)
    ids = levels.map(&:icon_upload_id).compact.uniq
    return levels if ids.empty?

    uploads = ::Upload.where(id: ids).index_by(&:id)
    levels.each do |level|
      level.association(:icon_upload).target = uploads[level.icon_upload_id]
    end
    levels
  end

  def self.icon_upload_valid?(upload)
    return false if upload.nil?
    ICON_EXTENSIONS.include?(upload.extension.to_s.downcase)
  end

  # Validates the enabled level sequence as a whole (first level 0, strictly
  # increasing min_exp). Used by the admin controller before saving changes.
  def self.collect_validation_errors(levels)
    errors = []

    if levels.empty?
      errors << I18n.t("user_levels.errors.at_least_one_level")
      return errors
    end

    enabled_levels = levels.select(&:enabled)
    if enabled_levels.empty?
      errors << I18n.t("user_levels.errors.at_least_one_level")
      return errors
    end

    sorted = enabled_levels.sort_by { |level| level.min_exp.to_i }

    if sorted.first.min_exp.to_i != 0
      errors << I18n.t("user_levels.errors.first_level_zero")
    end

    sorted.each_cons(2) do |a, b|
      if b.min_exp.to_i <= a.min_exp.to_i
        errors << I18n.t("user_levels.errors.min_exp_increasing")
        break
      end
    end

    numbers = levels.map(&:level)
    if numbers.uniq.size != numbers.size
      errors << I18n.t("user_levels.errors.duplicate_level")
    end

    errors
  end
end