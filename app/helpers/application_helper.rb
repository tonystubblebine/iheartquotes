# Methods added to this helper will be available to all templates in the application.
module ApplicationHelper

  def format_fortune(fortune)
    if fortune.match(/^"/) and fortune.match(/."/)
      fortune.sub!(/"/, "&ldquo;")
      fortune.sub!(/(.+)"/, '\1&rdquo;')
    end
    simple_format(fortune)
  end
end
