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

def add_to_ihq(quote, author, source, twitter_link)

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
  debugger
end

