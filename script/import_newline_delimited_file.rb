#!/usr/local/bin/ruby
ENV["RAILS_ENV"] ||= 'development'
require File.dirname(__FILE__) + '/../config/environment'
require 'breakpoint'

text = open(ARGV[0], 'r') {|f| f.read}
source = ARGV[1]
tags = ARGV[2]

fortunes = text.split(/\n\n/)
breakpoint
fortunes.each do |f|
  fortune = Fortune.new
 
  short_name = fortune.short_name = Fortune.make_short_name(f)
  
  fortune.fortune = f
  fortune.source = source
  short_name = fortune.short_name = fortune.source unless short_name
  index = 1
  until (index > 150) or (fortune.id and fortune.id > 0) do
    begin
      fortune.save
    rescue
      fortune.short_name = short_name + "_#{index.to_s}"
      index += 1
    end
  end
  fortune.tag_with(tags)
    
end
