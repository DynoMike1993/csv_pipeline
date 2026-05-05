# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "csv_pipeline"
require "tempfile"

module CsvSpecHelpers
  # Writes the given CSV content to a tempfile and yields its path. The
  # tempfile is cleaned up automatically when the block returns.
  def with_csv_file(content)
    Tempfile.create(["spec", ".csv"]) do |f|
      f.write(content)
      f.flush
      yield f.path
    end
  end
end

RSpec.configure do |config|
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
  config.include CsvSpecHelpers
end
