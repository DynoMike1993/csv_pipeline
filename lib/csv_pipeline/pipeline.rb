# frozen_string_literal: true

require_relative 'result'
require_relative 'rule'

module CsvPipeline
  class Pipeline
    attr_reader :field, :rules

    def initialize(field, rules: [])
      @field = field
      @rules = rules.dup
    end

    def add(rule = nil, &block)
      raise ArgumentError, 'pass a rule or a block, not both' if rule && block
      raise ArgumentError, 'rule must respond to #apply' if rule && !rule.respond_to?(:apply)

      @rules << (rule || BlockRule.new(&block))
      self
    end
    alias << add

    def call(value, row:)
      errors = []

      final = @rules.reduce(value) do |acc, rule|
        result = rule.apply(acc)
        errors << error_for(rule, result) if result.failure?
        result.value
      end

      [final, errors]
    end

    private

    def error_for(rule, result)
      {
        field: @field,
        rule: rule.class.name || rule.class.to_s,
        message: result.error
      }
    end

    class BlockRule
      def initialize(&block)
        @block = block
      end

      def apply(value)
        Result.success(@block.call(value))
      end
    end
  end
end
