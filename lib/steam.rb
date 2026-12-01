# frozen_string_literal: true

require_relative '../util/fetch'

class Steam # rubocop:disable Style/Documentation
  RESOLVE_VANITY_URL = 'ISteamUser/ResolveVanityURL/v1/'
  OWNED_GAMES = 'IPlayerService/GetOwnedGames/v1/'
  BASE_URL = 'https://api.steampowered.com'

  def self.get_user_steam_id(username)
    data = Util.fetch_data("#{BASE_URL}/#{RESOLVE_VANITY_URL}", key: ENV.fetch('STEAM_API_KEY'), vanityurl: username)

    response = data&.dig('response')
    response['steamid'] if response && response['success'] == 1
  end

  # Returns nil if the username doesn't resolve. A private profile returns
  # zero counts and an empty top_games list.
  def self.get_owned_games(username)
    steam_id = get_user_steam_id(username)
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
