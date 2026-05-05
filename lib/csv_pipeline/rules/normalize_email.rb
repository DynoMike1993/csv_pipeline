# frozen_string_literal: true

require_relative '../rule'

module CsvPipeline
  module Rules
    class NormalizeEmail < Rule::Transformation
      def transform(value)
        return value if value.nil?

        value.to_s.strip.downcase
      end
    end
  end
end
