require "test_helper"

class LegacyDumpImporterTest < ActiveSupport::TestCase
  DUMP = <<~'SQL'
    INSERT INTO `fortunes` VALUES (101,'it_works','It\'s \"quoted\".\r\nTab\there \\ and a null\0byte.\n','misc','2006-09-02 16:54:27','general',2,40),(102,NULL,'Second one','misc','2006-09-03 10:00:00',NULL,NULL,NULL);
    INSERT INTO `tags` VALUES (7,'misc','2006-09-04 22:46:14',NULL);
    INSERT INTO `taggings` VALUES (1,7,'Fortune',101,'2006-09-04 23:03:19',NULL),(2,7,'Fortune',101,'2006-09-04 23:03:19',NULL),(3,7,'Fortune',999,'2006-09-04 23:03:19',NULL);
    INSERT INTO `hearts` VALUES (1,101,'sess','1.2.3.4','2006-09-09 20:08:08'),(2,101,'sess2','1.2.3.5','2006-09-09 20:11:51');
  SQL

  setup do
    [ Heart, Tagging, Tag, Quote ].each(&:delete_all)
    @file = Tempfile.new([ "dump", ".sql" ])
    @file.write(DUMP)
    @file.flush
  end

  teardown { @file.close! }

  test "imports quotes, tags, taggings and hearts, keeping legacy ids" do
    result = LegacyDumpImporter.new(@file.path).import!
    assert_equal 2, result.quotes
    assert_equal 1, result.taggings, "duplicate and orphaned taggings are skipped"
    assert_equal 2, result.hearts

    quote = Quote.find(101)
    assert_equal "it_works", quote.slug
    assert_equal "It's \"quoted\".\nTab\there \\ and a nullbyte.\n", quote.body
    assert_equal 2, quote.score
    assert_equal [ "misc" ], quote.tag_names
    assert_equal Time.utc(2006, 9, 2, 16, 54, 27), quote.created_at

    other = Quote.find(102)
    assert_equal "second_one", other.slug
    assert_equal 10, other.character_count
  end

  test "new records get ids past the legacy ones" do
    LegacyDumpImporter.new(@file.path).import!
    assert_operator Quote.create!(body: "Fresh").id, :>, 102
  end
end
