# frozen_string_literal: true

require 'net/http'
require 'json'
require 'uri'
require_relative '../../util/fetch'

RSpec.describe Util do # rubocop:disable Metrics/BlockLength
  subject(:util) { described_class }

  let(:url) { 'https://example.com/hiscores' }
  let(:params) { { player: 'zezima' } }
  let(:http) { instance_double(Net::HTTP) }

  def build_response(klass, code, message, body = '')
    klass.new('1.1', code, message).tap do |res|
      allow(res).to receive(:body).and_return(body)
    end
  end

  def stub_http(response)
    allow(http).to receive(:request).and_return(response)
    allow(Net::HTTP).to receive(:start).and_yield(http)
  end

  # The full URL of the request fetch_data sent.
  def requested_url
    sent = nil
    expect(http).to have_received(:request) { |req| sent = req }
    sent.uri.to_s
  end

  describe '.fetch_data' do # rubocop:disable Metrics/BlockLength
    context 'when the response is successful (2xx)' do
      it 'returns the parsed JSON body' do
        stub_http(build_response(Net::HTTPOK, '200', 'OK', '{"name":"zezima","level":99}'))

        expect(util.fetch_data(url, params)).to eq('name' => 'zezima', 'level' => 99)
      end
    end

    context 'when the response is 404 Not Found' do
      it 'returns nil' do
        stub_http(build_response(Net::HTTPNotFound, '404', 'Not Found'))

        expect(util.fetch_data(url, player: 'nobody')).to be_nil
      end
    end

    context 'when the response is any other status' do
      it 'raises an error including the HTTP status code' do
        stub_http(build_response(Net::HTTPInternalServerError, '500', 'Internal Server Error'))

        expect { util.fetch_data(url, params) }.to raise_error(Util::HTTPError, /HTTP 500/)
      end

      it 'does not include the query string (which may hold an API key) in the error' do
        stub_http(build_response(Net::HTTPForbidden, '403', 'Forbidden'))

        expect { util.fetch_data(url, key: 'SECRET') }
          .to raise_error(Util::HTTPError) { |e| expect(e.message).not_to include('SECRET') }
      end
    end

    context 'when the request is made' do
      before { stub_http(build_response(Net::HTTPOK, '200', 'OK', '{}')) }

      it 'uses SSL' do
        util.fetch_data(url, params)

        expect(Net::HTTP).to have_received(:start).with('example.com', 443, hash_including(use_ssl: true))
      end

      it 'sets open and read timeouts of 5 seconds' do
        util.fetch_data(url, params)

        expect(Net::HTTP).to have_received(:start)
          .with(anything, anything, hash_including(open_timeout: 5, read_timeout: 5))
      end

      it 'sends a GET request' do
        util.fetch_data(url, params)

        expect(http).to have_received(:request).with(an_instance_of(Net::HTTP::Get))
      end
    end

    context 'when building the query string' do
      before { stub_http(build_response(Net::HTTPOK, '200', 'OK', '{}')) }

      it 'adds a single param to the url' do
        util.fetch_data(url, player: 'zezima')

        expect(requested_url).to eq('https://example.com/hiscores?player=zezima')
      end

      it 'adds every param in the hash, in order' do
        util.fetch_data('https://api.steampowered.com/IPlayerService/GetOwnedGames/v1/',
                        key: 'abc123', steamid: '76561197960287930', include_appinfo: 1)

        expect(requested_url).to eq(
          'https://api.steampowered.com/IPlayerService/GetOwnedGames/v1/' \
          '?key=abc123&steamid=76561197960287930&include_appinfo=1'
        )
      end

      it 'accepts string keys as well as symbol keys' do
        util.fetch_data(url, 'player' => 'zezima')

        expect(requested_url).to eq('https://example.com/hiscores?player=zezima')
      end

      it 'URL-encodes the values' do
        util.fetch_data(url, player: 'Iron Man & Co')

        expect(requested_url).to eq('https://example.com/hiscores?player=Iron+Man+%26+Co')
      end

      it 'sends the url unchanged when no params are given' do
        util.fetch_data(url)

        expect(requested_url).to eq('https://example.com/hiscores')
      end
    end

    context 'when the request times out' do
      it 'propagates the timeout error' do
        allow(Net::HTTP).to receive(:start).and_raise(Net::OpenTimeout)

        expect { util.fetch_data(url, params) }.to raise_error(Net::OpenTimeout)
      end
    end

    context 'when the body is not valid JSON' do
      it 'raises a JSON::ParserError' do
        stub_http(build_response(Net::HTTPOK, '200', 'OK', '<html>not json</html>'))

        expect { util.fetch_data(url, params) }.to raise_error(JSON::ParserError)
      end
    end
  end
end
