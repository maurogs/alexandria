require "test_helper"

class MemoryDateParserTest < ActiveSupport::TestCase
  test "parses day/month/year with time" do
    result = MemoryDateParser.call("12/06/2027 21:00")

    assert_equal 2027, result.time.year
    assert_equal 6, result.time.month
    assert_equal 12, result.time.day
    assert_equal 21, result.time.hour
    assert_not result.all_day
  end

  test "parses long Spanish dates as all day" do
    result = MemoryDateParser.call("12 de junio de 2027")

    assert_equal 6, result.time.month
    assert_equal 12, result.time.day
    assert result.all_day
  end

  test "parses ISO dates" do
    result = MemoryDateParser.call("2027-06-12")
    assert_equal 2027, result.time.year
    assert result.all_day
  end

  test "understands tomorrow" do
    result = MemoryDateParser.call("mañana")
    assert_equal Date.current + 1, result.time.to_date
    assert result.all_day
  end

  test "returns nil for text that is not a date" do
    assert_nil MemoryDateParser.call("comprar pan")
  end
end
