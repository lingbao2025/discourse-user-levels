# frozen_string_literal: true

class UserLevelAward < ActiveRecord::Base
  self.table_name = "user_level_awards"

  validates :user_id, presence: true
  validates :source, presence: true
  validates :reference, presence: true, uniqueness: { scope: :user_id }
  validates :points, numericality: { only_integer: true, greater_than: 0 }

  def self.for_user(user_id, limit = 50)
    where(user_id: user_id).order(created_at: :desc, id: :desc).limit(limit)
  end
end
