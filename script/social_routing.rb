APP_PATH = File.expand_path('../../config/application',  __FILE__)
require File.expand_path('../../config/boot',  __FILE__)

require 'rubygems'
require 'ruby-debug'
require 'twitter'
require 'tumblr'

# Todos
# - recognize authors that are @twitter names and get the right information
# - have author meta data for twitter name
# - moderation mechanism for merging author names
# - way to capture if there's no name
# - way to spot if the quote is in the database somehow
def parse_status(status)
  if status.match(/^\s*@/)
    puts "SKIP: @reply"
  elsif status.match(/previous quote/i)
    puts "SKIP: continuation"
  elsif md = status.match(/(.*)~(.*)via(.*)/)
    quote = md[1].strip
    quote.sub!(/^["'](.+)["']$/, "\\1")
    return {:quote => quote, :author => md[2].strip, :via => md[3].strip}
  else
    puts "UNRECOGNIZABLE"
  end
end

def post_to_tumblr(quote, author, via)
begin
  document = <<EOD
---
type: quote
source: #{author} via <a href="http://twitter.com/#{via}">#{via}</a>
state: published
tags: quote, quotes, iheartquotes
format: html
group: the-real-i-heart-quotes.tumblr.com
send-to-twitter: no
---
#{quote}
EOD

  document.strip!
puts "POSTING TO TUMBLR"
  response = Tumblr.new("tony@crowdvine.com", "madhatt3r").post(document).perform
rescue
end
end

def post_to_facebook(quote, author)
puts "POSTING TO FACEBOOK"
  post = "#{quote} ~ #{author}"
  system("php", "/home/tony/projects/fbcmd/fbcmd/old/dtompkins-fbcmd-c65a8d9/fbcmd.php", "ppost", "138599766182457", post)
end

TWITTER_CONSUMER_KEY = "DsgnKdHe4lQZeJvj4DrUfQ"
TWITTER_CONSUMER_SECRET = "210BlNkJnJWqdBg0yJnbBarOwojdt6x3UDmEtLoM"
TWITTER_ACCESS_TOKEN = "14286544-iZX7kOHrZzDaxNLSBsvaxz2Y4cH332viiNnKMmXR0"
TWITTER_ACCESS_SECRET = "4TLcoPE7j6NuqWFUV5FugSs2QS7W78CkJB4uU9WbE"

Twitter.configure do |config|
  config.consumer_key = TWITTER_CONSUMER_KEY
  config.consumer_secret = TWITTER_CONSUMER_SECRET
  config.oauth_token = TWITTER_ACCESS_TOKEN
  config.oauth_token_secret = TWITTER_ACCESS_SECRET
end

@client = Twitter::Client.new

@client.user_timeline("iheartquotes").each do |status|
  next unless Time.parse(status.created_at) > (Time.now - (60*60))
  puts "\n\n" + status.text
  if hash = parse_status(status.text) and hash.kind_of?(Hash)
    puts "QUOTE: " + hash[:quote]
    puts "AUTHOR: " + hash[:author]
    puts "VIA: " + hash[:via]
    post_to_tumblr(hash[:quote], hash[:author], hash[:via])
    post_to_facebook(hash[:quote], hash[:author])
  end
end

