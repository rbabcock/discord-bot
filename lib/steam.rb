# frozen_string_literal: true

require_relative '../util/fetch'

class Steam # rubocop:disable Style/Documentation
  RESOLVE_VANITY_URL = 'ISteamUser/ResolveVanityURL/v1/'
  OWNED_GAMES = 'IPlayerService/GetOwnedGames/v1/'
  BASE_URL = 'https://api.steampowered.com'
  STEAM_ID_REGEX = /\A7656119\d{10}\z/
  VANITY_REGEX = /\A[A-Za-z0-9_-]{3,32}\z/

  def self.valid_input?(input)
    input.match?(STEAM_ID_REGEX) || input.match?(VANITY_REGEX)
  end

  def self.format_games(data)
    lines = data[:top_games].map do |g|
      name = g[:name].length > 30 ? g[:name][0, 29].to_s : "#{g[:name]}:"
      format('%<name>-30s %<hours>8.1f h', name: name, hours: g[:hours])
    end

    summary = "Owned: **#{data[:game_count]}** | Played: **#{data[:played_games]}**"
    return "#{summary}\nNo playtime to show (the profile or game details may be private)." if lines.empty?

    "#{summary}\n'''\n**Top Ten Most Played Games**\n#{lines.join("\n")}\n'''"
  end

  # Accepts a SteamID64 or a custom URL name; returns the SteamID64 or nil.
  def self.resolve_steam_id(input)
    input.match?(STEAM_ID_REGEX) ? input : get_user_steam_id(input)
  end

  def self.get_user_steam_id(username)
    data = Util.fetch_data("#{BASE_URL}/#{RESOLVE_VANITY_URL}", key: ENV.fetch('STEAM_API_KEY'), vanityurl: username)

    response = data&.dig('response')
    response['steamid'] if response && response['success'] == 1
  end

  # Accepts a SteamID64 or a custom URL name. Returns nil if it doesn't resolve.
  # A private profile returns zero counts and an empty top_games list.
  def self.get_owned_games(input)
    steam_id = resolve_steam_id(input)
    return nil unless steam_id

    data = Util.fetch_data("#{BASE_URL}/#{OWNED_GAMES}", key: ENV.fetch('STEAM_API_KEY'), steamid: steam_id,
                                                         include_appinfo: 1)

    games = data&.dig('response', 'games') || []
    played = played_games(games)
    { game_count: data&.dig('response', 'game_count') || 0, played_games: played.count, top_games: top_games(played) }
  end

  def self.played_games(games)
    games.select { |g| g['playtime_forever'].positive? }
  end

  def self.top_games(played, limit = 10)
    played
      .max_by(limit) { |g| g['playtime_forever'] }
      .map { |g| { name: g['name'], hours: (g['playtime_forever'] / 60.0).round(1) } }
  end
end
