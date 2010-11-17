#!/usr/bin/ruby
ENV["RAILS_ENV"] ||= 'development'
require File.dirname(__FILE__) + '/../config/environment'
require 'net/http'
require 'uri'
fortune = Fortune.find_rand(:max_characters => 160)

url = "http://twitter.com/statuses/update.xml?status=#{URI.escape(fortune.fortune)}"

http = Net::HTTP.new('twitter.com')
http.start do |http|
  request = Net::HTTP::Post.new('/statuses/update.xml')
  request.basic_auth 'iheartquotes@tonystubblebine.com', 'castle123'
  request.set_form_data({:status => fortune.fortune}, ';')
  response = http.request(request)
  response.value
  puts response.body
end 



