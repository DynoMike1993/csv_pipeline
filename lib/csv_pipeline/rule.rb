# frozen_string_literal: true

require_relative 'result'

module CsvPipeline
  class Rule
    def apply(_value)
      raise NotImplementedError, "#{self.class} must implement #apply"
    end

    class Transformation < Rule
      def apply(value)
        Result.success(transform(value))
      end

      def transform(_value)
        raise NotImplementedError, "#{self.class} must implement #transform"
      end
    end

    class Validation < Rule
      def apply(value)
        if valid?(value)
          Result.success(value)
        else
          Result.failure(error_message(value), value: value)
        end
      end

      def valid?(_value)
        raise NotImplementedError, "#{self.class} must implement #valid?"
      end

      def error_message(_value)
        'validation failed'
      end
    end
  end
end
