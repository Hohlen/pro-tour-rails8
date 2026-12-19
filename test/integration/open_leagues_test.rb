require "test_helper"

class OpenLeaguesTest < ActionDispatch::IntegrationTest
  LINES = <<~TXT
    ALPHA|Zulu Gridiron|2024|2026-01-11|2026-09-20|One And Done|$100|http://alpha.test|true|24|12|$2,400
    BETA|Amen Corner|2020|2026-04-09|2026-09-20|Let It Ride|$50|http://beta.test|TRUE|||
    GAMMA|Closed Club|2019|2026-01-11|2026-09-20|Let It Ride|$0|http://gamma.test|false|10|3|$300
    EPSILON|No Prize League|2021|2026-01-11|2026-09-20|One And Done|$0|http://epsilon.test|true|8|0|$0
    DELTA|Old Line League|2018|2026-01-11|2026-09-20|One And Done|$75|http://delta.test
  TXT

  setup do
    travel_to Time.zone.local(2026, 6, 1)
    @dir = Dir.mktmpdir
    path = File.join(@dir, "league_listings.txt")
    File.write(path, LINES)
    @original_path = Rails.configuration.x.league_listings_path
    Rails.configuration.x.league_listings_path = path
  end

  teardown do
    Rails.configuration.x.league_listings_path = @original_path
    FileUtils.remove_entry(@dir)
  end

  test "lists only the leagues accepting new players, by name" do
    get open_leagues_path

    assert_response :success
    assert_equal [ "Amen Corner", "Zulu Gridiron" ], league_names
    assert_select ".lgTableCard-title", "2026 Open Leagues"
    assert_select ".lgTableCard-count", "2 leagues"
  end

  test "has a green banner and says how to reach a commissioner" do
    get open_leagues_path

    assert_select ".lgTableCard.lgTableCard--green .lgTableCard-head"
    assert_select ".lgNote", 2
    assert_select ".lgNote", /use the Contact Us link at the bottom of each page/
    assert_select ".lgNote", /The Prizes tab is only displayed to logged-in users/
  end

  test "leaves out an accepting league whose prize pool was $0, but not one with no previous season" do
    get open_leagues_path

    assert_not_includes league_names, "No Prize League"
    assert_includes league_names, "Amen Corner"
  end

  test "shows each league's entry fee" do
    get open_leagues_path

    assert_select ".lgTable thead th", "Entry Fee"
    assert_equal [ "$50", "$100" ],
                 css_select("tr[data-league-filter-target=row] td:nth-child(5)").map { |td| td.text.strip }
  end

  test "shows last season's numbers, with a dash where there are none" do
    get open_leagues_path

    assert_equal [ %w[— — —], [ "24", "12", "$2,400" ] ],
                 css_select("tr[data-league-filter-target=row]").map { |row| row.css("td").to_a.last(3).map { |td| td.text.strip } }
  end

  test "sorts by the sort parameter, and ignores one it doesn't know" do
    get open_leagues_path(sort: "start_date")
    assert_equal [ "Zulu Gridiron", "Amen Corner" ], league_names
    assert_select "select#sort_by option[selected][value=?]", "/open_leagues?sort=start_date", "Start Date"

    get open_leagues_path(sort: "bogus")
    assert_response :success
    assert_equal [ "Amen Corner", "Zulu Gridiron" ], league_names
  end

  test "asks search engines not to index it, unlike the Leagues page" do
    get open_leagues_path
    assert_select "meta[name=robots][content='noindex,nofollow']"

    get leagues_path
    assert_select "meta[name=robots][content='index,follow']"
  end

  test "nothing on the site links to it" do
    [ root_path, leagues_path ].each do |path|
      get path
      assert_select "a[href*=open_leagues]", count: 0
    end

    %w[sitemap.xml robots.txt].each do |file|
      assert_no_match(/open_leagues/, Rails.public_path.join(file).read)
    end
  end

  test "the Leagues page still lists every league, without the new columns" do
    get leagues_path

    assert_select "tr[data-league-filter-target=row]", 5
    assert_select ".lgTable thead th", 4
  end

  test "says so when no league is accepting" do
    File.write(Rails.configuration.x.league_listings_path, LINES.lines.last)

    get open_leagues_path

    assert_select ".lgTable-empty", "No leagues are accepting new players right now."
  end

  private

  def league_names
    css_select(".lgTable tbody tr td:nth-child(2) a").map(&:text)
  end
end
