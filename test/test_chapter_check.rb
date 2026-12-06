require "minitest/autorun"
require "open3"
require "rbconfig"
require_relative "../lib/chapter_check"

class ChapterCheckTest < Minitest::Test
  def test_parses_and_normalizes_chapters
    chapters = ChapterCheck.parse("# intro\n0:00:00 Start\n00:02:05  Main part  \n")
    assert_equal [[0, "00:00:00", "Start"], [125, "00:02:05", "Main part"]],
      chapters.map { |chapter| [chapter.seconds, chapter.timestamp, chapter.title] }
  end

  def test_skips_blank_lines_and_comments
    chapters = ChapterCheck.parse("\n# note\n00:00:00 Start\n")
    assert_equal 1, chapters.length
  end

  def test_rejects_malformed_lines_and_bad_clock_values
    error = assert_raises(ChapterCheck::ValidationError) do
      ChapterCheck.parse("00:00:00 Start\n00:70:00 Bad clock\nnot a chapter\n")
    end
    assert_equal 2, error.errors.length
    assert_match(/invalid timestamp/, error.errors.first)
    assert_match(/expected HH:MM:SS/, error.errors.last)
  end

  def test_requires_timestamps_to_increase
    error = assert_raises(ChapterCheck::ValidationError) do
      ChapterCheck.parse("00:00:00 Start\n00:01:00 First\n00:01:00 Duplicate\n00:00:30 Backwards\n")
    end
    assert_equal 2, error.errors.length
    assert error.errors.all? { |message| message.include?("must increase") }
  end

  def test_checks_optional_media_duration
    error = assert_raises(ChapterCheck::ValidationError) do
      ChapterCheck.parse("00:00:00 Start\n00:03:00 Too late\n", duration: "00:02:59")
    end
    assert_match(/past the media duration/, error.errors.first)
  end

  def test_reports_empty_input
    error = assert_raises(ChapterCheck::ValidationError) { ChapterCheck.parse("\n# no chapters\n") }
    assert_equal ["No chapters found."], error.errors
  end

  def test_cli_formats_valid_input
    root = File.expand_path("..", __dir__)
    output, status = Open3.capture2e(RbConfig.ruby, "#{root}/exe/chaptercheck", "--duration", "00:10:00", "-", stdin_data: "00:00:00 Intro\n00:02:00 Topic\n")
    assert status.success?, output
    assert_equal "00:00:00 Intro\n00:02:00 Topic\n", output
  end
end
