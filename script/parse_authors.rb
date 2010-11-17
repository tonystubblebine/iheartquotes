#!/usr/local/bin/ruby
ENV["RAILS_ENV"] ||= 'development'
require File.dirname(__FILE__) + '/../config/environment'
require 'breakpoint'
fortunes = Fortune.find(:all)

fortunes.each do |f|
  md = f.fortune.match(/^(.+)\Z/)

  tags = []

  next if f.source.match(/joel_on|friends|vulgar/)

  if md
    last_line = md[1]
    
    if r = last_line.match(/(Zaphod|Karl Hess|Paul Muad'dib|Adil Hoxha|Alexander Pope|Heraclitus|Reinhold Niebuhr|Frank Herbert|Milton|Vorlon Ambassador Kosh Naranek|Joseph Heller|Ursula K. Le Guin|Robert A. Heinlein|Daniel Keys|Jack London|J.D. Salinger|Leo Tolstoy|William Least|Akrio Kurosawa|Plato|Henry David Thoreau|Albert Einstein|Franz Schubert|Richard Bach|Ayn Rand|Anthony Kennedy|Benjamin Franklin|William Pitt|Thomas Paine|Ralph Waldo Emerson|Nietzsche|Peter De Vries|Ambrose Bierce|Indigo Girls|Dire Straits|Boetcker|Thomas Jefferson|Lyndon Johnson|Doug Larson|George Bernard Shaw|Louise Beal|Adlai Stevenson|Van Gogh|Harold R. McAlindon|B.\s*F.\s*Skinner|Jonathan Swift|Samuel Beckett|e.\s*e.\s*cummiings|E.\s*M.\s*Forster|Victor Hugo|W. Somerset Maugham|Hermann Hesse|Isaac Newton|Dalai Lama|Lao Tzu|Ivan Turgenev|Austin Phelps|Barbara Hambly|Harvard|Jimi Hendrix|Henry Ward Beecher|Isaac Asimov|Douglas Adams|Spoc|Franz Kafka|Truman|Dave Barry|Emily Dickenson|Aldous Huxley|John Steinbeck|Mark Twain|Shakespeare|Kernighan & Plaugher|Philip Larkin|Bart Simpson|Forrest Gump|Arrakis|Marc A. Volovic|pratchett|Harry Thurston Peck|H.*L.*Mencken|Samuel Beckett|John Keats|J.*R.*R.*Tolkien|Ludwig Wittgenstein|Donald Knuth|The Blues Brothers|Victor Borge|Larry Wall|Benjamin Franklin|Ashleigh Brilliant|Calvin|Steve Dwire|Rusty Russel|Nadav Har'El|Eran Keidar|Colin Mochrie|Ovid|Chuck Norris|Leonard Peikoff|Dave Peacock|Shlomi Fish|Muli Ben-Yehuda|slashdot|Linux Kernel|Linus Torvalds|chromatic)/i)
      tags << r[1]
    elsif r = last_line.match(/#(\w+)/)
      tags << r[1]
    elsif r = last_line.match(/as sung by ([\w\.\s']+\w).*"([^"]+)"/)
      tags << r[1]
      tags << r[2]
    elsif r = last_line.match(/as sung by ([\w\.\s']+\w)/)
      tags << r[1]
    elsif r = last_line.match(/(?:Excerpt from|Quote from).*"([^"])"/)
      tags << r[1]
    elsif r = last_line.match(/-- from/)
      #do nothing
    elsif r = last_line.match(/\(by ([\w\.\s']+\w)/)
      tags << r[1]
    elsif r = last_line.match(/\(([\w\.\s']+\w)\)/)
      tags << r[1]
    elsif r = last_line.match(/- (Marge|Homer|Bart|Mr. Burns|Maggie|Krusty|Sideshow Bob|Bleedin' Gums Murphy|Apu|Principal Skinner|Flanders)/)
      tags << r[1]
    elsif r = last_line.match(/-from "([\w\.\s']+\w)" by ([\w\.\s']+\w)/)
      tags << r[1]
      tags << r[2]
    elsif r = last_line.match(/-\s*([\w\.\s\']+\w).*by ([\w\.\s\']+\w)/)
      tags << r[1]
      tags << r[2]
    elsif r = last_line.match(/By ([\w\.\s]+\w)/)
      tags << r[1]
    elsif r = last_line.match(/-\s*([\w\.\s']+\w)/)
      tags << r[1]
    end

    #post filters
    tags.each do |tag|
      tag.gsub!(/ n$/, "")

      if tag.match(/^\d/)
        next
      end
      tag.gsub!(/^\s+/, '')
      tag.gsub!(/\s+$/, '')
      tag.gsub!(/\s\s+/, ' ')
      tag.gsub!(/actor |actress /i, "")
      tag.gsub!(/ (and|in) .*/, "")
      tag.gsub!(/^(by|comedian|composer|est.) /i, '')
      tag.gsub!(/Bill Joy 6/, 'Bill Joy')
      if tag.match(/^a /i) || \
         tag.match(/^(age|after|abuse|about|absolute)/i) || \
         tag.match(/^.{20}/) || \
         tag.match(/^'/) || \
         tag.match(/^(ad|air|a.k.a.|episode|and|an|at|be|as|at|aware|based) /i) || \
         tag.match(/^(and|bi|an|ad|baud|at|bean|beaten|because)$/i) || \
         tag.match(/^(A 25|Aaaaaaargh|A analysis of Neo|AAP|Aaron|ab|A Beta 3|ache|acting relief|action|acto knife or something|actually|ad |adacto|Adam was Eve's mother|addressed stamped envelope along with it|Ad for the new VW Corrado|ad infinitum|adixto|administrate|adorned log|Advertisement|advertising for the computer game|Aid bandages first appeared on the market in 1921|Aid originally went|Air |aircraft battery|A. L|alike contest|all of them on its head)/i)
        next
      end
    stop_list = ["because", "beer", "being", "belts are to cars", "binary only", "bind me", "bit", "bitty screw drivers", "bit whore", "Blackboard in", "bmp", "bol is become Fut", "bone steak", "Book title", "boo today", "born first lady", "Box gaming console", "brain fried", "bran muffin", "bred", "breed interference", "bull", "burning", "bus dumped", "But does it work", "but not startle", "but so are thunder", "Button", "button suits", "cakes", "calling", "calm", "can you direct me", "card exchanges", "card Monty", "care", "car ride", "cartoon", "case", "caused ailment", "caving society", "cent bagel", "Chicago Reader 10", "Chicago Reader 3", "Chicago Reader 4", "Chicago Reader 5", "Chick", "chilling words", "Chip out of me", "choke up on this", "circa 1920", "comin", "COMMITTEE", "common sense", "CommUNIXque 1", "Company", "compatible", "compliance", "confused", "Confusion", "contrast", "control", "core", "CORE", "core dumped", "Core dumped", "core now", "cough", "counts as two", "critical", "criticism", "cube", "curse twice", "cut", "cut dress", "cut it here", "damaged is bad", "Day", "days for setup", "D.C. App.181", "ddt", "de", "Dead", "death in Haiti", "death star", "Declared", "DEC's SPR", "decto", "dee", "DEFERRED", "depression", "description from", "designing a car", "destruct", "destruction", "dicto", "dimensional pinhead", "diminution", "dipping", "disclosures", "distance caw", "diving", "D movies with", "dollar", "dollar bill", "do nothing", "Do not incorrige", "do not open Windows", "Don't get mad", "don't re", "Doo", "door", "door neighbor", "dory", "DOS", "DOS must die", "DOS or ASCII", "down", "down cruise", "down have crack up", "dramatist", "drive failure", "driver executed", "driving home", "dryly", "Dublin 1993", "ducks", "due to gravity", "Dum", "ed", "education films", "ed up", "eight second call", "elephant gun", "employed", "entered the lander", "entropy", "esteem", "except a lawn mower", "eyed", "eyed ass", "eyed peas are", "eyed responds", "fachat", "failing to prepare", "farmer", "fashioned", "fb10", "fed weapon", "feeding scum", "field", "Files", "Filmbook excerpt", "fils", "first", "First Draft", "Fish Heads", "fit the case", "fitting IVY", "fix divine", "flat", "Flat", "flavored cat food", "Flint", "flog", "flying butterflies", "foo", "foolin' around", "foot", "foot bulk cable", "foot five", "fop that I am", "For dieters", "Ford in paradise", "Ford's last", "Forget palm", "For heavy dieters", "formerly December", "forming", "for real", "for strength", "For the sperm whale", "Fortune cookie", "Fortune Cookie", "four", "four inches. Rather", "fr", "free", "free programs", "friend", "friendly", "FRIENDLY", "friendly action", "FRILLS flight", "from", "From", "From abcnews.com", "from a Fremen song", "From a poem", "From a speech", "From a Sydney", "From Henry Ford Sr", "From Ken Arnold's", "From Slashdot.org", "frying president", "furlong", " G", "garde", "gathering", "gendered thing", "genus homo", "get even", "get lost", "get odd", "getting huffy", "given right", "giving", "giving her money", "go", "Go", "God", "God rest his soul", "gosh", "guard it well", "guess", "guesser", "Guess who", "Guide Announcement", "HA", "HAC", "Hag", "haired people", "haired women", "halftime", "hand", "handed", "handed hooker", "handed keyboard", "handed men", "handed or left", "handed remark", "handed sword", "hand smoke", "Harpoon a Honda", "Harq al", "hasku", "hate relationship", "headphone jack", "Heard on Noahs' ark", "Heart", "hearted", "he'll kill you", "Hello", "help", "help groups", "he made so many", "Henri Fr", "her actions", "here today", "hesitate", "He Was My Brother", "Hey", "Hey, Schoolgirl", "high pitched squeak", "hippie", "his brother", "history museum", "Hitch", "hitter going", "hole", "home exam", "Homer's boss", "Honor", "horse", "hospital visit", "hot", "hour traffic jam", "http", "huh", " i", "I Am a Rock", "I came", "I can't afford it", "i.e. Bob", "if there is one", "if you have none", "if you're quick", "ignorant", "ignored", "I have seen the FUN", "ihuxw", "iialan", "i isharat tashyi", "I'm", "I'm an INTELLECTUAL", "I'm a pseudo", "I'm well", "in", "In 1937", "in America", "in buzzer", "inch", "inch segments", "inch tongue", "including this one", "In jail in One Fish", "in meat freezer", "in movie", "In Ocho Rios", "in POGO", "inquire within", "ins", "INSPECTOR NO. 2", "intellectual", "Interesting Times", "interface", "in that class", "in value", "in Window Blocked", "iron in his hands", "is", "Isaiah 56", "I see food", "Is it contagious", "ism", "Iso", "It always sticks", "it brings bad luck", "items", "it has habits", "it has to be done", "It makes sense", "it's", "it's about to", "it's all his fault", "it's cheap", "it's not just a job", "it sometimes works", "it was lying on top", "it works", "I would say", "i Yar", "Java", "Job 16", "John 11", "just add Windows", "just this once", " K", "K4", "KEY", "key keyboard", "kick him", "knowledge", "known drunks", "knownness", "Koheleth Rabbah 7", "laden as men's", "laid plans of mice", "lanterns", "lasts", "Late In The Evening", "later edited out", "lawn won", "legalize bingo", "legged than no", "legislative bodies", "lengthwise", "less", "letter word", "level manager", "lice roadblock", "life crises", "like manner", "line", "linear", "line real time way", "Lisa wakes up ill", "lives", "Local ordinance", "logical conclusion", "long bumwad tube", "long wait", "looking man near", "loose living", "looting humor", "Love It or Leave It", "Lovers",
    "lover sub", "Lovin' Spoonful", "Lowell", " M", "made", "mah", "mail", "make fewer", "make that 5", "Man 1", "MANIPULATE THE DATA", "man with four balls", "mat", "matter", "Matthew 19", "Matthew 5", "May 1984", "Me", "meat is drawn", "member our bodies", "men", "Men 55", "message from", "MG", "midmorning", "million microphones", "mindedness out", "minded pinko", "Mind Over Matter", "minute ride", "MM", "modem", "motto of jerks", "move the beach", "Moving Pictures", "Mt", "much better", "MUU", "my mind is made up", "my pack hurts", "nail", "Name", "narrate others", "nature", "necked Nazi", "needed basis", "needed gap", "nighter", "nine hands went up", "nishin", "nog", "no knob", "no mists",
    "not a door", "Not Chaucer", "not in the U.S", "nots die", "not sick", "Not Was", "Nov. 1959", "nucks", "Nuff said", "number year", "observance", "of", "of Batman fame", "of bliss", "off", "off of the Big Bang", "off t", "offtopic", "of somebody else", "of The Doors", "ography", "oh", "OH", "O'Henry", "oh. Look", "old Valley girls", "On", "one", "only 10", "only kidding", "on Mace", "Ooh", "Opportunity", "or", "or 1.7 times a week", "or .62 of a mile", "or clear", "ordering them beer", "or give it back", "or have a VASECTOMY", "or I am going to", "or just Britain", "or rested", "or tornado", "other patrons", "others merely swell", "oui", "ounce pound cake", "Out of the Blue", "Overs", "owner", "pack", "Packard", "pack of beer", "pack of Trojans", "p after", "paper tree", "paranoia shot", "Part 1", "Part 2", "participants", "Part One", "path", "Patterns", "pause", "paw", "PC", "Peer", "penah", "people", "pep talk", "perest", "per se", "phone", "physical objects", "pictured at left", "piece", "pilot", "placing", "plated silver", "play hockey", "play it to have fun", "please empty", "please leave", "police", "poolside",
    "population", "poster bed", "POURED pre", "powered", "pre", "Presse", "pressed", "project", "proof", "Proverbs 15", "Proverbs 19", "Proverbs 3", "Psalms 18", "q1", "QLX", "quality oil", "Qura. It was Islam", "QYX", "race", "rain", "ramps for arms", "RAM stuff", "Randomly produced", "ration", "ray film.  In 1956", "Reach out", "Realistic", "reality", "Rebecca West", "REBEC of Ginaz", "REBEC OF GINAZ", "Record Title", "Redd Foxx", "Red Rubber Ball", "Red Smith", "Reebus Kneebus", "Reed College cheer", "referential acronym", "referentiality", "regulated families", "reliant", "rely on them", "Remove", "res", "resuscitation", "rich", "ride man", "righteously", "righteousness", "Romans 13", "Rule 46", "ry an", "shirt", "shirts", "shits in between", "shoe store clerk", "Shooty", "short", "shown in 1928", "sic", "sigh", "sight", "silence", "Sir", "sized children", "size dog to age 11", "Size Homer", "Sketch is to art", "skirts", "sky", "sleep till noon", "sleeve dress shirts", "slightly modified", "slims", "smoker", "smokers", "smoking radio ad", "snatchings", "snicker", "soaked sand", "so day for you", "so far", "sorry", "sort", "sort of", "so UP yours", "speaking countries", "speed mountain bike", "spiking werld", "spot", "springs", "stained", "staring", "started snickering", "Startide Rising", "starve a rat today", "stay home", "steal", "stiffling laughter", "still used today", "stolen", "stop flight", "stop laughing", "study of", "style to recuperate", "suck your thumb",
    "sufficient", "Summer 1987", "Superchicken", "SURFING", "SXX90CH", "Sy", "take from the", "talaqi yawm at", "tale", "tall fences", "taqwa", "tastic", "tasting rock", "tax free", "tay", "tech.com", "technical people", "Technolorata", "tellers", "tempered", "term harm caused", "term relationship", "terri", "than", "That", "that is his folly", "That no", "the", "The", "The 5th Wave", "The actual title is", "the alien guy", "the amenable", "the inch", "the moving finger", "themselves", "the name stuck", "then he is finished", "then hire the chaff", "the rear door", "the time I was 40", "the user", "the way", "they", "they applaud", "third child", "third of the time", "THIRTEEN TIMES", "this", "this time", "thons", "thoughtfully", "three", "through nightgown", "time", "timer", "Times", "time systems", "timw", "TIP", "tired", "T.K", "tm", "to", "To", "tock noise", "to find a purpose", "to Greensleeves", "tombstone", "TONE CHEMISTRY SET", "to second base", "To the tune of", "touring the estate", "traffic", "travellers", "truths", "try management", "turn", "two teeth", "ug", "uh", "unground", "Unknown source", "unproven", "unsent",
    "until you lose", "up", "up ATM", "up band", "Up in the attic", "up is invented", "uploading it", "UP ONE MORE TIME", "uppers", "ups", "ups understand", "up truck", "up with", "up your hard drive", "us", "user", "user adventure game", "user password", "user read it", "usually silver", "usually the non", "v6", "van", "vault champion", "Vegetable", "versa", "very puzzled", "vi", "vote for an orgy", "vvvv", "w4k", "wa", "wait a sec", "war", "watt lightbulb", "way split", "wbogardt", "weapon", "wear yourself out", "WEEK CRISIS", "week period", "Weiner", "Western", "wetter. Oops", "W.G", "Whack", "what", "what a catch", "Wheeler", "where am I", "where is it", "which varies", "white", "widow said it", "wife's name", "Winning sentence", "wise", "wishers", "with", "with 90 numbers", "with a gun", "without remedy", "Wittgenstein", "WOO", "woods", "WOP", "Worf", "work", "worker", "Worker", "workers", "worn phrase", "Wow", "WRU", " X", "Xenophon", "XOX232", "XOXTM99", "XT", "X Windows", "yards", "year", "Year Language",
    "years", "Yeats", "yet", "yi Ism", "yo", "Yo", "you card", "you cut them up", "you don't", "You first", "Young", "you're here today", "you're still a rat", "your heart", "Yours hopefully", "zade", "Zaphod being cool", "Zaphod in paradise",]
      if stop_list.include?(tag) 
        next
      end

      original = tag
      tag.downcase!
      tag.gsub!(/[\W]/, '_')
      tag.gsub!(/__+/, '_')
      breakpoint
      exit
      puts tag
   
      tag_obj = Tag.find_or_create_by_name(tag)
      tag_obj.raw_name = original
      tag_obj.save

      unless f.taggings.to_a.find {|x| x.tag_id == tag_obj.id}
        f.taggings << Tagging.create(:taggable => f,
                                     :raw_name => original,
                                     :tag => tag_obj)
      end
    end
  end
end




