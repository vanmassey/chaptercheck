# frozen_string_literal: true

module ChapterCheck
  Chapter = Struct.new(:seconds, :timestamp, :title, keyword_init: true)

  class ValidationError < StandardError
    attr_reader :errors

    def initialize(errors)
      @errors = errors
      super(errors.join("\n"))
    end
  end

  TIMESTAMP = /\A(\d{1,}):([0-5]\d):([0-5]\d)\z/
  LINE = /\A\s*(\d{1,}:\d{2}:\d{2})\s+(.+?)\s*\z/

  def self.to_seconds(value)
    match = TIMESTAMP.match(value.to_s)
    raise ArgumentError, "expected HH:MM:SS, got #{value.inspect}" unless match

    hours, minutes, seconds = match.captures.map(&:to_i)
    (hours * 3600) + (minutes * 60) + seconds
  end

  def self.format_timestamp(seconds)
    hours, remainder = seconds.divmod(3600)
    minutes, secs = remainder.divmod(60)
    Kernel.format("%02d:%02d:%02d", hours, minutes, secs)
  end

  def self.parse(text, duration: nil)
    max_seconds = duration.nil? ? nil : to_seconds(duration)
    chapters = []
    errors = []
    previous_seconds = nil

    text.each_line.with_index(1) do |line, line_number|
      stripped = line.strip
      next if stripped.empty? || stripped.start_with?("#")

      match = LINE.match(line)
      unless match
        errors << "Line #{line_number}: expected HH:MM:SS followed by a title."
        next
      end

      timestamp, title = match.captures
      begin
        seconds = to_seconds(timestamp)
      rescue ArgumentError
        errors << "Line #{line_number}: invalid timestamp #{timestamp.inspect}."
        next
      end

      if previous_seconds && seconds <= previous_seconds
        errors << "Line #{line_number}: timestamps must increase (#{timestamp})."
        next
      end

      if max_seconds && seconds > max_seconds
        errors << "Line #{line_number}: #{timestamp} is past the media duration."
        next
      end

      chapters << Chapter.new(seconds:, timestamp: format_timestamp(seconds), title:)
      previous_seconds = seconds
    end

    errors << "No chapters found." if chapters.empty? && errors.empty?
    raise ValidationError, errors unless errors.empty?

    chapters
  end

  def self.format(chapters)
    chapters.map { |chapter| "#{chapter.timestamp} #{chapter.title}" }.join("\n")
  end
end
