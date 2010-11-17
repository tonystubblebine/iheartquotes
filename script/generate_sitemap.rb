#!/usr/local/bin/ruby
ENV["RAILS_ENV"] ||= 'development'
require File.dirname(__FILE__) + '/../config/environment'

Tag.find(:all).each do |tag|
  puts "http://www.iheartquotes.com/tags/#{tag.name}"
end

Fortune.find(:all).each do |fortune|
  puts "http://www.iheartquotes.com/fortune/show/#{fortune.short_name}"
end

