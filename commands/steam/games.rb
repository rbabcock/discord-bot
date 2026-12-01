# frozen_string_literal: true

require_relative '../../lib/steam'
require_relative '../../models/players'
require_relative '../../lib/command_helper'

module Commands
  module SteamGames # rubocop:disable Style/Documentation
    def self.register(bot) # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
      CommandHelper.register(bot, :steam_games, 'Look up steam games for a user') do |cmd|
        cmd.string('username', 'Username for Steam Account', required: false)
      end

      bot.application_command(:steam_games) do |event| # rubocop:disable Metrics/BlockLength
        linked = Players.steam_id(event.user.id).to_s
        steam_id = event.options['username'].to_s.strip
        steam_id = linked if steam_id.empty?

        if steam_id.empty?
          event.respond(content: "Give me a steam username, or link yours first with '/set_steam'.", ephemeral: true)
          next
        end

        unless Steam.valid_input?(steam_id)
          event.respond(content: "That doesn't look like a valid Steam username or SteamID.", ephemeral: true)
          next
        end

        event.defer

        begin
          data = Steam.get_owned_games(steam_id)

          if data
            event.edit_response do |builder|
              builder.add_embed do |embed|
                embed.color = 0xC8AA6E
                if linked.casecmp?(steam_id)
                  embed.author = { name: event.user.display_name,
                                   icon_url: event.user.avatar_url }
                end
                embed.footer = { text: 'Data from Steam User Api' }
                embed.description = Steam.format_games(data)
              end
            end
          else
            event.edit_response(content: "Couldn't find steam profile for **#{steam_id}**.")
          end
        rescue StandardError => e
          warn "games error: #{e.class}: #{e.message}"
          event.edit_response(content: "Couldn't reach the Steam User API right now. Try again in a bit.")
        end
      end
    end
  end
end
