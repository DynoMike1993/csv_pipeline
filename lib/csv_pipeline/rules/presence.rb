# frozen_string_literal: true

require_relative '../rule'

module CsvPipeline
  module Rules
    class Presence < Rule::Validation
      def valid?(value)
        return false if value.nil?
        return false if value.respond_to?(:strip) && value.strip.empty?

        true
      end

      def error_message(_value)
        'must be present'
      end
    end
  end
end
