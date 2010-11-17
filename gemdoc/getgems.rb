#!/usr/bin/ruby

require 'rubygems'
require 'pp'
require 'breakpoint'

Gem.manage_gems

ri = Gem::RemoteInstaller.new

gems = {} 

ri.search("")[0].each do |spec|
  unless gems.has_key?(spec.name) and gems[spec.name].version.to_s > spec.version.to_s
    gems[spec.name] = spec
  end
end

caches = ri.source_index_hash
sources = ri.sources
pp sources

gems.each do |key, spec|
  begin
    puts spec.name + spec.version.to_s + "\n"
    destination = gem_path(spec.full_name) 
    next if File.exists?(destination)
    ri.download_gem(destination, sources[0], spec)
  rescue
    puts "* couldn't find " + spec.full_name + "\n"
  end
end

# foreach spec
gems.each do |key,spec|
  # if file and not doc directory
  next unless File.exists?(gem_path(spec.full_name))
  next unless File.exists?(doc_path(spec.full_name))

  #  make sure there isn't already a data file
  #  untar file
  system("tar", "xvf", gem_path(spec.full_name))
  #  untar/zip data
  #  rdoc
  #  copy doc directory
end 


# foreach spec
# write html link and description
# rdoc -S

def doc_path(name)
  "/home/tony/projects/gemdoc/doc/" + name
end

def gem_path(name)
  "/home/tony/projects/gemdoc/gems/" + name + ".gem"
end
