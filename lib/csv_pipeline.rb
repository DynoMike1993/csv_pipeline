# frozen_string_literal: true

require_relative 'csv_pipeline/version'
require_relative 'csv_pipeline/result'
require_relative 'csv_pipeline/rule'
require_relative 'csv_pipeline/pipeline'
require_relative 'csv_pipeline/processor'

require_relative 'csv_pipeline/rules/strip'
require_relative 'csv_pipeline/rules/normalize_email'
require_relative 'csv_pipeline/rules/default_value'
require_relative 'csv_pipeline/rules/presence'
require_relative 'csv_pipeline/rules/format'

module CsvPipeline
end
