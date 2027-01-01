require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "terms page has the DMCA instructions" do
    get terms_url
    assert_response :success
    assert_select "h1", "Terms of use and copyright"
    assert_select "h2#dmca"
    assert_select "li", text: /good faith/
    assert_select "li", text: /penalty of perjury/
    assert_match(/Counter-notice/, response.body)
  end

  test "the contact email is shown when it is configured" do
    Rails.configuration.x.contact_email = "notices@example.com"
    get terms_url
    assert_select "a[href='mailto:notices@example.com']"
  ensure
    Rails.configuration.x.contact_email = nil
  end

  test "the footer links to the terms" do
    get root_url
    assert_select "footer a[href='/terms']"
  end

  test "the API page documents the MCP server and the random quote API" do
    get api_docs_url
    assert_select "h2#mcp"
    assert_select "h2#random"
    assert_select "code", text: /claude mcp add --transport http iheartquotes http/
    %w[search_quotes find_quotes_by_meaning get_quote random_quote quotes_by_category find_categories related_quotes writing_prompt].each do |name|
      assert_select "code", text: name
    end
  end
end
