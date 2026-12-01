# frozen_string_literal: true

require 'uri'
require 'net/http'
require 'json'

module Util # rubocop:disable Style/Documentation
  class HTTPError < StandardError # rubocop:disable Style/Documentation
    attr_reader :status

    def initialize(url, status)
      @status = status
      super("#{url} returned HTTP #{status}")
    end
  end

  def self.fetch_data(url, params = {}) # rubocop:disable Metrics/MethodLength
    uri = URI.parse(url)
    uri.query = URI.encode_www_form(params) unless params.empty?

    res = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', open_timeout: 5,
                                              read_timeout: 5) do |http|
      http.request(Net::HTTP::Get.new(uri))
    end

    case res
    when Net::HTTPSuccess then JSON.parse(res.body)
    when Net::HTTPNotFound then nil
    else raise HTTPError.new(url, res.code)
    end
  end
end
