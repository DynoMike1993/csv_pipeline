# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CsvPipeline::Processor do
  let(:processor) { described_class.new }

  describe '#field' do
    it 'creates a new pipeline for the given field' do
      pipeline = processor.field(:email)

      expect(pipeline).to be_a(CsvPipeline::Pipeline)
      expect(pipeline.field).to eq(:email)
    end

    it 'returns the same pipeline on repeated calls so rules can be added incrementally' do
      first = processor.field(:email) { |p| p.add(CsvPipeline::Rules::Strip.new) }
      second = processor.field(:email) { |p| p.add(CsvPipeline::Rules::Presence.new) }

      expect(first).to be(second)
    end
  end

  describe '#process_file' do
    it 'parses CSV with headers and returns one ProcessedRow per data row' do
      processor.field(:email) { |p| p.add(CsvPipeline::Rules::NormalizeEmail.new) }

      with_csv_file("email\nALICE@X.COM\nBob@Y.com\n") do |path|
        results = processor.process_file(path)

        expect(results.size).to eq(2)
        expect(results.map { |r| r.data[:email] }).to eq(['alice@x.com', 'bob@y.com'])
      end
    end

    it 'emits valid? = true when no rule fails for a row' do
      processor.field(:email) do |p|
        p.add(CsvPipeline::Rules::NormalizeEmail.new)
        p.add(CsvPipeline::Rules::Presence.new)
        p.add(CsvPipeline::Rules::EmailFormat.new)
      end

      with_csv_file("email\nalice@example.com\n") do |path|
        results = processor.process_file(path)
        expect(results.first).to be_valid
        expect(results.first.errors).to be_empty
      end
    end

    it 'emits valid? = false and collects errors for invalid rows' do
      processor.field(:email) do |p|
        p.add(CsvPipeline::Rules::Presence.new)
        p.add(CsvPipeline::Rules::EmailFormat.new)
      end

      with_csv_file("email\n\n") do |path|
        row = processor.process_file(path).first

        expect(row).not_to be_valid
        expect(row.errors.map { |e| e[:message] }).to include('must be present', 'is not a valid email')
      end
    end

    it 'tags every error with the row index' do
      processor.field(:email) { |p| p.add(CsvPipeline::Rules::Presence.new) }

      with_csv_file("email\n\nok\n\n") do |path|
        results = processor.process_file(path)
        bad_indexes = results.flat_map { |r| r.errors.map { |e| e[:row_index] } }

        expect(bad_indexes).to eq([0, 2])
      end
    end

    it 'preserves the original value when transformations are applied' do
      processor.field(:email) { |p| p.add(CsvPipeline::Rules::NormalizeEmail.new) }

      with_csv_file("email\n  ALICE@X.COM  \n") do |path|
        results = processor.process_file(path)

        expect(results.first.original[:email]).to eq('  ALICE@X.COM  ')
        expect(results.first.data[:email]).to eq('alice@x.com')
      end
    end

    it 'leaves fields that have no pipeline unchanged' do
      processor.field(:email) { |p| p.add(CsvPipeline::Rules::NormalizeEmail.new) }

      with_csv_file("email,name\nA@B.com,  Alice  \n") do |path|
        results = processor.process_file(path)
        expect(results.first.data[:name]).to eq('  Alice  ')
      end
    end

    it 'handles an empty CSV (headers only) without errors' do
      processor.field(:email) { |p| p.add(CsvPipeline::Rules::Presence.new) }

      with_csv_file("email\n") do |path|
        expect(processor.process_file(path)).to eq([])
      end
    end
  end

  describe 'end-to-end pipeline composition' do
    it 'applies multiple field pipelines independently in one pass' do
      processor.field(:email) do |p|
        p.add(CsvPipeline::Rules::NormalizeEmail.new)
        p.add(CsvPipeline::Rules::Presence.new)
        p.add(CsvPipeline::Rules::EmailFormat.new)
      end
      processor.field(:name) do |p|
        p.add(CsvPipeline::Rules::Strip.new)
        p.add(CsvPipeline::Rules::DefaultValue.new("anonymous"))
      end

      csv = <<~CSV
        email,name
        ALICE@X.COM, Alice
        not-an-email,
        ,Charlie
      CSV

      with_csv_file(csv) do |path|
        results = processor.process_file(path)

        expect(results[0].data).to eq(email: 'alice@x.com', name: 'Alice')
        expect(results[0]).to be_valid

        expect(results[1].data).to eq(email: 'not-an-email', name: 'anonymous')
        expect(results[1].errors.first).to include(field: :email, message: 'is not a valid email')

        expect(results[2].data).to eq(email: nil, name: 'Charlie')
        expect(results[2].errors.map { |e| e[:message] }).to include('must be present')
      end
    end

    it 'supports user-defined custom rules without modifying the library' do

      country_validator = Class.new(CsvPipeline::Rule::Validation) do
        ALLOWED = %w[PL DE FR US].freeze
        def valid?(value)
          ALLOWED.include?(value.to_s.upcase)
        end
        def error_message(_v)
          'is not a recognized country'
        end
      end.new

      processor.field(:country) { |p| p.add(country_validator) }

      with_csv_file("country\nPL\nXX\n") do |path|
        results = processor.process_file(path)

        expect(results[0]).to be_valid
        expect(results[1].errors.first[:message]).to eq('is not a recognized country')
      end
    end
  end
end
