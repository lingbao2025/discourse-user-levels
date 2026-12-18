# frozen_string_literal: true

class AddIconUploadToUserLevels < ActiveRecord::Migration[7.0]
  def up
    add_column :user_levels, :icon_upload_id, :bigint
    add_index :user_levels, :icon_upload_id
  end

  def down
    remove_index :user_levels, :icon_upload_id
    remove_column :user_levels, :icon_upload_id
  end
end