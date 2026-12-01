# frozen_string_literal: true

require_relative '../lib/hi_scores'
require_relative '../lib/steam'
require_relative '../lib/database'

class Players < ActiveRecord::Base # rubocop:disable Style/Documentation
  validates :discord_id, presence: true, uniqueness: true
  validates :osrs_name, format: { with: Hiscores::NAME_REGEX }, allow_nil: true
  validates :steam_id, format: { with: Steam::STEAM_ID_REGEX }, allow_nil: true

  def self.link_osrs(discord_id, name)
    with_connection do
      find_or_initialize_by(discord_id: discord_id.to_s).update(osrs_name: name)
    end
  end

  def self.link_steam(discord_id, steam_id)
    with_connection do
      find_or_initialize_by(discord_id: discord_id.to_s).update(steam_id: steam_id)
    end
  end

  def self.osrs_name(discord_id)
    with_connection do
      find_by(discord_id: discord_id.to_s)&.osrs_name
    end
  end

  def self.steam_id(discord_id)
    with_connection do
      find_by(discord_id: discord_id.to_s)&.steam_id
    end
  end

  def self.unlink(discord_id)
    with_connection do
      where(discord_id: discord_id.to_s).delete_all
    end
  end
end
