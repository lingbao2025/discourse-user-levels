# frozen_string_literal: true

class UserLevelState < ActiveRecord::Base
  self.table_name = "user_level_states"

  validates :user_id, presence: true, uniqueness: true
  validates :highest_level, numericality: { only_integer: true, greater_than_or_equal_to: 1 }

  belongs_to :user, optional: false

  def self.for_user(user_id)
    find_by(user_id: user_id) || create!(user_id: user_id, highest_level: 1)
  rescue ActiveRecord::RecordNotUnique
    find_by!(user_id: user_id)
  end

  def self.upgrade!(user_id, level_number, level_id)
    state = for_user(user_id)
    return state if state.highest_level >= level_number

    state.update!(highest_level: level_number, highest_level_id: level_id)
    state
  rescue ActiveRecord::RecordNotUnique
    retry
  end
end
