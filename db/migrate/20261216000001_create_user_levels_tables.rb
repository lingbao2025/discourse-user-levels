# frozen_string_literal: true

class CreateUserLevelsTables < ActiveRecord::Migration[7.0]
  def up
    create_table :user_levels do |t|
      t.integer :level, null: false
      t.string :title, null: false
      t.integer :min_exp, null: false, default: 0
      t.string :color
      t.string :icon
      t.text :description
      t.boolean :enabled, null: false, default: true
      t.timestamps
    end

    add_index :user_levels, :level, unique: true
    add_index :user_levels, %i[min_exp level]

    create_table :user_level_states do |t|
      t.integer :user_id, null: false
      t.integer :highest_level, null: false, default: 1
      t.bigint :highest_level_id
      t.timestamps
    end

    add_index :user_level_states, :user_id, unique: true

    create_table :user_level_awards do |t|
      t.integer :user_id, null: false
      t.string :source, null: false
      t.string :reference, null: false
      t.integer :points, null: false
      t.string :description
      t.bigint :gamification_score_event_id
      t.integer :granted_by_id
      t.timestamps
    end

    add_index :user_level_awards, %i[user_id reference], unique: true
    add_index :user_level_awards, %i[user_id created_at]

    seed_default_levels!
  end

  def down
    drop_table :user_level_awards
    drop_table :user_level_states
    drop_table :user_levels
  end

  private

  def seed_default_levels!
    now = Time.current

    rows = [
      { level: 1, title: "新手上路", min_exp: 0, color: "#6b7280", icon: "star", description: "刚刚加入论坛的新朋友" },
      { level: 2, title: "初出茅庐", min_exp: 200, color: "#10b981", icon: "star", description: "开始活跃，崭露头角" },
      { level: 3, title: "小有名气", min_exp: 1500, color: "#3b82f6", icon: "star", description: "在论坛已有一定知名度" },
      { level: 4, title: "论坛常客", min_exp: 4500, color: "#8b5cf6", icon: "star", description: "常驻论坛，贡献不断" },
      { level: 5, title: "资深达人", min_exp: 10800, color: "#f59e0b", icon: "award", description: "资深玩家，经验丰富" },
      { level: 6, title: "传奇元老", min_exp: 28800, color: "#ef4444", icon: "crown", description: "论坛传奇，德高望重" },
    ]

    rows.each do |row|
      next if UserLevel.exists?(level: row[:level])

      UserLevel.create!(
        row.merge(
          enabled: true,
          created_at: now,
          updated_at: now,
        ),
      )
    end
  end
end
