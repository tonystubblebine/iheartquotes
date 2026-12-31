require "test_helper"

class TagTest < ActiveSupport::TestCase
  test "parse handles quotes, commas and whitespace" do
    assert_equal [ "foo bar", "baz", "qux" ], Tag.parse('"foo bar", baz   qux')
    assert_equal [], Tag.parse("  ")
    assert_equal [], Tag.parse(nil)
  end

  test "display_name" do
    assert_equal "misc stuff", tags(:misc_stuff).display_name
  end

  test "popular takes the most used tags, alphabetized by display name" do
    assert_equal [ "fortune" ], Tag.popular(1).map(&:name)

    all = Tag.popular(10)
    assert_includes all.map(&:name), "fortune"
    assert_equal all.map(&:display_name).sort, all.map(&:display_name)
  end

  test "related_tags are tags on shared quotes" do
    assert_equal [ "misc_stuff" ], tags(:fortune).related_tags.map(&:name)
    assert_empty tags(:dune).related_tags
  end

  test "names are unique" do
    assert_not Tag.new(name: "fortune").valid?
  end
end
