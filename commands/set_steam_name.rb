# frozen_string_literal: true

require_relative '../lib/steam'
require_relative '../models/players'
require_relative '../lib/command_helper'

module Commands
  module SetSteam # rubocop:disable Style/Documentation
    def self.register(bot) # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
      CommandHelper.register(bot, :set_steam, 'Set Steam name that will be tied to your discord_id') do |cmd|
        cmd.string('username', 'Steam Username', required: true)
      end

      bot.application_command(:set_steam) do |event|
        username = event.options['username'].to_s.strip

        unless Steam.valid_input?(username)
          event.respond(content: "That doesn't look like a valid Steam username or SteamID.", ephemeral: true)
          next
        end

        event.defer(ephemeral: true)
        steam_id = Steam.resolve_steam_id(username)

        if steam_id.nil?
          event.edit_response(content: "Couldn't find a Steam profile for **#{username}**.")
          next
        end

        Players.link_steam(event.user.id, steam_id)
        event.edit_response(content: "Saved! your Steam Username is set to **#{username}**. " \
        'You can run `/steam_games` with no name to look yourself up.')
      end
    end
  end
end
