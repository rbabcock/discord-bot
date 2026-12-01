# frozen_string_literal: true

class AddSteamId < ActiveRecord::Migration[8.1] # rubocop:disable Style/Documentation
  def change
    add_column :players, :steam_id, :string
    change_column_null :players, :osrs_name, true
  end
end
