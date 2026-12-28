require 'minitest/autorun'
require 'minitest/mock'
require_relative '../api/index'

class GistCountTest < Minitest::Test
  Request = Struct.new(:query)

  class Response < Hash
    attr_accessor :status, :body
  end

  class GistPage < Net::HTTPOK
    attr_reader :body

    def initialize(gists)
      super('1.1', '200', 'OK')
      @body = JSON.generate(gists)
    end
  end

  def render_badge(query)
    response = Response.new
    Handler.call(Request.new(query), response)
    response
  end

  def test_counts_all_pages
    pages = [[{}, {}], [{}], []]
    requests = []
    fetch = lambda do |uri|
      requests << uri.request_uri
      GistPage.new(pages.fetch(requests.size - 1))
    end

    Net::HTTP.stub(:get_response, fetch) do
      response = render_badge('username' => 'octocat')
      assert_equal 200, response.status
      assert_equal 'image/svg+xml', response['Content-Type']
      assert_match(/>\s*3\s*<\/text>/, response.body)
      assert_equal (1..3).map { |n| "/users/octocat/gists?page=#{n}" }, requests
    end
  end

  def test_empty_account_in_light_theme
    page = GistPage.new([])
    Net::HTTP.stub(:get_response, page) do
      response = render_badge('username' => 'octocat', 'theme' => 'light')
      assert_match(/>\s*0\s*<\/text>/, response.body)
      assert_includes response.body, 'url(#grad1)'
    end
  end

  def test_missing_username
    Net::HTTP.stub(:get_response, ->(*) { flunk 'unexpected HTTP request' }) do
      response = render_badge({})
      assert_equal 404, response.status
      assert_includes response.body, 'Username not found'
    end
  end
end
