# frozen_string_literal: true

require 'uri'
require 'net/http'
require 'json'

class Util
  def fetch_data(url, encode_param, param_value)
    uri = URI.parse(url)
    query_param(uri, encode_param, param_value)

    req = Net::HTTP::Get.new(uri)

    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 5) { |http| http.request(req) }

    case res
    when Net::HTTPSuccess then JSON.parse(res.body)
    when Net::HTTPNotFound then nil
    else raise "#{url} return HTTP #{res.code}"
    end
  end

  def query_param(uri, param, value)
    uri.query = URI.encode_www_form({ param => value })
  end
end
