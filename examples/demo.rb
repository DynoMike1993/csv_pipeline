#!/usr/bin/env ruby
# frozen_string_literal: true

# Demo: run a pipeline over examples/users.csv and print the results.
#
# Usage:  ruby -Ilib examples/demo.rb
#     or: bundle exec ruby examples/demo.rb  (if you've gemified it)

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'csv_pipeline'

# A custom rule defined here in user-land — no library modification required.
# This demonstrates the extensibility goal from the brief.
class CountryWhitelist < CsvPipeline::Rule::Validation
  ALLOWED = %w[PL DE FR US GB].freeze

  def valid?(value)
    ALLOWED.include?(value.to_s.upcase)
  end

  def error_message(value)
    "#{value.inspect} is not in the allowed country list (#{ALLOWED.join(', ')})"
  end
end

processor = CsvPipeline::Processor.new

processor.field(:email) do |p|
  p.add(CsvPipeline::Rules::NormalizeEmail.new)
  p.add(CsvPipeline::Rules::Presence.new)
  p.add(CsvPipeline::Rules::EmailFormat.new)
end

processor.field(:name) do |p|
  p.add(CsvPipeline::Rules::Strip.new)
  p.add(CsvPipeline::Rules::DefaultValue.new('anonymous'))
end

processor.field(:country) do |p|
  p.add(CsvPipeline::Rules::Strip.new)
  p.add(CountryWhitelist.new)
end

results = processor.process_file(File.expand_path('users.csv', __dir__))

valid, invalid = results.partition(&:valid?)

puts '=' * 70
puts "Processed #{results.size} rows  ->  #{valid.size} valid, #{invalid.size} invalid"
puts '=' * 70

results.each do |row|
  status = row.valid? ? 'OK ' : 'BAD'
  puts
  puts "[#{status}] Row #{row.index}: #{row.data.inspect}"
  row.errors.each do |err|
    puts "       - #{err[:field]}: #{err[:message]}"
  end
end
