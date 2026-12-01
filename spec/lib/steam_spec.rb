# frozen_string_literal: true

require_relative '../../lib/steam'
require_relative '../../util/fetch'

RSpec.describe Steam do # rubocop:disable Metrics/BlockLength
  let(:fake_id) { '76561190000000000' }
  let(:fake_vanity) { 'fakesteamuser' }
  let(:bad_input) { '1dasf32156d4f*@!' }
  let(:fake_key) { 'fake-api-key' }
  let(:endpoint) { "#{Steam::BASE_URL}/#{Steam::RESOLVE_VANITY_URL}" }
  let(:owned_endpoint) { "#{Steam::BASE_URL}/#{Steam::OWNED_GAMES}" }
  let(:top_games) do
    {
      game_count: 42,
      played_games: 3,
      top_games: [
        { name: 'Portal 2', hours: 25.5 },
        { name: 'Half-Life 2', hours: 12.0 },
        { name: 'Team Fortress 2', hours: 3.2 }
      ]
    }
  end

  let(:private_profile) do
    {
      game_count: 42,
      played_games: 15,
      top_games: []
    }
  end

  describe '.valid_input' do
    it 'checks if the STEAM_ID regex' do
      expect(described_class.valid_input?(fake_id)).to eq(true)
    end

    it 'checks if the Vanity Regex match' do
      expect(described_class.valid_input?(fake_vanity)).to eq(true)
    end

    it 'return false if input does not match either regex' do
      expect(described_class.valid_input?(bad_input)).to eq(false)
    end
  end

  describe '.format_games' do
    context 'with a private profile' do
      it 'should format the data and show the game_count and played games' do
        expect(described_class.format_games(private_profile)).to include('Owned: **42** | Played: **15**').and include('No playtime to show (the profile or game details may be private).')
      end
    end

    context 'with a public profile' do
      it 'should format the data and show top ten games along with hours' do
        expect(described_class.format_games(top_games)).to include('Played: **3**').and include('**Top Ten Most Played Games**')
        expect(described_class.format_games(top_games)).to include('Portal 2:')
      end
    end
  end

  describe '.resolve_steam_id' do # rubocop:disable Metrics/BlockLength
    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STEAM_API_KEY').and_return(fake_key)
    end

    context 'when given a SteamID64' do
      it 'returns it without calling the API' do
        allow(Util).to receive(:fetch_data)

        expect(described_class.resolve_steam_id(fake_id)).to eq(fake_id)
        expect(Util).not_to have_received(:fetch_data)
      end
    end

    context 'when given a vanity name that exists' do
      before do
        allow(Util).to receive(:fetch_data)
          .with(endpoint, key: fake_key, vanityurl: fake_vanity)
          .and_return({ 'response' => { 'steamid' => fake_id, 'success' => 1 } })
      end
      it 'returns the resolved SteamID64' do
        expect(described_class.resolve_steam_id(fake_vanity)).to eq(fake_id)
      end
    end

    context 'when given a vanity name that does not exist' do
      before do
        allow(Util).to receive(:fetch_data)
          .with(endpoint, key: fake_key, vanityurl: fake_vanity)
          .and_return({ 'response' => { 'success' => 42, 'message' => 'No match' } })
      end

      it 'returns nil' do
        expect(described_class.resolve_steam_id(fake_vanity)).to be_nil
      end
    end
  end

  describe '.get_owned_games' do
    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STEAM_API_KEY').and_return(fake_key)
    end

    context 'given a public account' do
      before do
        allow(Util).to receive(:fetch_data)
          .with(endpoint, key: fake_key, vanityurl: fake_vanity)
          .and_return({ 'response' => { 'steamid' => fake_id, 'success' => 1 } })

        allow(Util).to receive(:fetch_data)
          .with(owned_endpoint, key: fake_key, steamid: fake_id, include_appinfo: 1)
          .and_return({ 'response' => { 'game_count' => 3, 'games' => [{ 'name' => 'Portal 2', 'playtime_forever' => 25_000 },
                                                                       { 'name' => 'Half-Life 2',
                                                                         'playtime_forever' => 12_000 },
                                                                       { 'name' => 'Team Fortress 2',
                                                                         'playtime_forever' => 32_000 }] } })
      end
      it 'should return the users games_count, played_games count, and top games' do
        expect(described_class.get_owned_games(fake_vanity)).to include(played_games: 3).and include(game_count: 3)
      end
    end
  end
end
