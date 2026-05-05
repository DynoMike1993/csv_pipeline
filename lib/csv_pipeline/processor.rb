# frozen_string_literal: true

require 'csv'
require_relative 'pipeline'

module CsvPipeline
  class Processor
    ProcessedRow = Struct.new(:index, :data, :errors, :original, keyword_init: true) do
      def valid?
        errors.empty?
      end
    end

    def initialize
      @pipelines = {}
    end

    def field(name, &block)
      pipeline = (pipelines[name.to_sym] ||= Pipeline.new(name.to_sym))
      block&.call(pipeline)
      pipeline
    end

    def process_file(path, **csv_opts)
      csv_opts = { headers: true, header_converters: :symbol }.merge(csv_opts)
      rows = CSV.read(path, **csv_opts)

      rows.each_with_index.map do |row, idx|
        process_row(row, idx)
      end
    end

    private

    attr_reader :pipelines

    def process_row(row, index)
      original = row.to_h
      data = original.dup
      errors = []

      pipelines.each do |field, pipeline|
        new_value, field_errors = pipeline.call(data[field], row: data)

        data[field] = new_value

        errors.concat(field_errors.map { |e| e.merge(row_index: index) })
      end

      ProcessedRow.new(
        index: index,
        data: symbolize_keys(data),
        errors: errors,
        original: symbolize_keys(original)
      )
    end

    def symbolize_keys(hash)
      hash.each_with_object({}) { |(k, v), h| h[k.to_sym] = v }
    end
  end
end
