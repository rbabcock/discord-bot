# frozen_string_literal: true

require 'net/http'
require 'json'
require 'uri'
require_relative '../../util/fetch'

RSpec.describe Util do # rubocop:disable Metrics/BlockLength
  subject(:util) { described_class.new }

  let(:url) { 'https://example.com/hiscores' }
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

  describe '#fetch_data' do # rubocop:disable Metrics/BlockLength
    context 'when the response is successful (2xx)' do
      it 'returns the parsed JSON body' do
        stub_http(build_response(Net::HTTPOK, '200', 'OK', '{"name":"zezima","level":99}'))

        expect(util.fetch_data(url, 'player', 'zezima')).to eq('name' => 'zezima', 'level' => 99)
      end
    end

    context 'when the response is 404 Not Found' do
      it 'returns nil' do
        stub_http(build_response(Net::HTTPNotFound, '404', 'Not Found'))

        expect(util.fetch_data(url, 'player', 'nobody')).to be_nil
      end
    end

    context 'when the response is any other status' do
      it 'raises an error including the HTTP status code' do
        stub_http(build_response(Net::HTTPInternalServerError, '500', 'Internal Server Error'))

        expect { util.fetch_data(url, 'player', 'zezima') }.to raise_error(RuntimeError, /HTTP 500/)
      end
    end

    context 'when the request is made' do
      before { stub_http(build_response(Net::HTTPOK, '200', 'OK', '{}')) }

      it 'uses SSL' do
        util.fetch_data(url, 'player', 'zezima')

        expect(Net::HTTP).to have_received(:start).with('example.com', 443, hash_including(use_ssl: true))
      end

      it 'sets open and read timeouts of 5 seconds' do
        util.fetch_data(url, 'player', 'zezima')

        expect(Net::HTTP).to have_received(:start)
          .with(anything, anything, hash_including(open_timeout: 5, read_timeout: 5))
      end

      it 'sends a GET request to the given url' do
        util.fetch_data(url, 'player', 'zezima')

        expect(http).to have_received(:request) do |req|
          expect(req).to be_a(Net::HTTP::Get)
          expect(req.uri.to_s).to eq('https://example.com/hiscores?player=zezima')
        end
      end
    end

    context 'when the request times out' do
      it 'propagates the timeout error' do
        allow(Net::HTTP).to receive(:start).and_raise(Net::OpenTimeout)

        expect { util.fetch_data(url, 'player', 'zezima') }.to raise_error(Net::OpenTimeout)
      end
    end

    context 'when the body is not valid JSON' do
      it 'raises a JSON::ParserError' do
        stub_http(build_response(Net::HTTPOK, '200', 'OK', '<html>not json</html>'))

        expect { util.fetch_data(url, 'player', 'zezima') }.to raise_error(JSON::ParserError)
      end
    end
  end

  describe '#query_param' do
    let(:uri) { URI.parse(url) }

    it 'sets the query string on the uri using the given param and value' do
      util.query_param(uri, 'player', 'zezima')

      expect(uri.query).to eq('player=zezima')
    end

    it 'URL-encodes the value' do
      util.query_param(uri, 'player', 'Iron Man & Co')

      expect(uri.query).to eq('player=Iron+Man+%26+Co')
      expect(uri.to_s).to eq('https://example.com/hiscores?player=Iron+Man+%26+Co')
    end
  end
end
