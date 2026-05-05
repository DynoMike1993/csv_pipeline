# frozen_string_literal: true

require_relative '../rule'

module CsvPipeline
  module Rules
    class Format < Rule::Validation
      def initialize(pattern, message: nil)
        super()
        @pattern = pattern
        @message = message
      end

      def valid?(value)
        return false if value.nil?

        @pattern.match?(value.to_s)
      end

      def error_message(_value)
        @message || 'does not match required format'
      end
    end

    class EmailFormat < Format
      DEFAULT_PATTERN = /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/.freeze

      def initialize(pattern: DEFAULT_PATTERN, message: 'is not a valid email')
        super(pattern, message: message)
      end
    end
  end
end
