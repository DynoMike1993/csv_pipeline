# frozen_string_literal: true

require_relative '../rule'

module CsvPipeline
  module Rules
    class DefaultValue < Rule::Transformation
      def initialize(default)
        super()
        @default = default
      end

      def transform(value)
        blank?(value) ? default : value
      end

      private

      attr_reader :default

      def blank?(value)
        value.nil? || (value.respond_to?(:strip) && value.strip.empty?)
      end
    end
  end
end
