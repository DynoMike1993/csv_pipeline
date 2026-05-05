# frozen_string_literal: true

require_relative '../rule'

module CsvPipeline
  module Rules
    class Strip < Rule::Transformation
      def transform(value)
        value.respond_to?(:strip) ? value.strip : value
      end
    end
  end
end
