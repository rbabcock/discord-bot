# frozen_string_literal: true

require 'net/http'
require 'json'
require 'uri'
require_relative '../../util/fetch'

RSpec.describe Util do
  subject(:util) { described_class.new }

  let(:url) { 'https://example.com/hiscores' }

  describe '#fetch_data' do
    context 'when the response is successful (2xx)' do
      it 'returns the parsed JSON body'
    end

    context 'when the response is 404 Not Found' do
      it 'returns nil'
    end

    context 'when the response is any other status' do
      it 'raises an error including the HTTP status code'
    end

    context 'when the request is made' do
      it 'uses SSL'
      it 'sets open and read timeouts of 5 seconds'
      it 'sends a GET request to the given url'
    end

    context 'when the request times out' do
      it 'propagates the timeout error'
    end

    context 'when the body is not valid JSON' do
      it 'raises a JSON::ParserError'
    end
  end

  describe '#query_param' do
    it 'sets the query string on the uri using the given param and value'
    it 'URL-encodes the value'
  end
end
