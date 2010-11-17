class AddGenre < ActiveRecord::Migration
  def self.up
    add_column :fortunes, :genre, :string
    # pop culture
    pop = %w{ calvin
    forrestgump
    friends
    futurama
    holygrail
    simon_garfunkel
    powerpuff
    simpsons_cbg
    simpsons_chalkboard
    simpsons_homer
    simpsons_ralph
    south_park
    starwars
    xfiles }

    # general
    general = %w{ codehappy
    ethnic
    fortune
    liberty
    literature
    misc
    murphy
    oneliners
    racism
    riddles
    rkba
    shlomif
    shlomif_fav
    stephen_wright }

    # religious
    religious = %w{ bible
    contentions
    osho }

    # scifi
    scifi = %w{ cryptonomicon
    discworld
    dune
    hitchhiker }

    # geek
    geek = %w{esr
    humorix_misc
    humorix_stories
    joel_on_software
    macintosh
    math
    mav_flame
    osp_rules
    paul_graham
    prog_style
    subversion}

    fortunes = Fortune.find(:all)
    fortunes.each do |f|
      if geek.include?(f.source)
        f.genre = "geek"
      elsif pop.include?(f.source)
        f.genre = "pop"
      elsif general.include?(f.source)
         f.genre = "general"
      elsif religious.include?(f.source)
        f.genre = "religious"
      elsif scifi.include?(f.source)
        f.genre = "scifi"
      end
      f.save
    end
  end

  def self.down
  end
end
