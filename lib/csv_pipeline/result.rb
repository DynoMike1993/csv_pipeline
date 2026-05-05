# frozen_string_literal: true

module CsvPipeline
  class Result
    attr_reader :value, :error

    def self.success(value)
      new(value: value, success: true)
    end

    def self.failure(error, value: nil)
      new(value: value, error: error, success: false)
    end

    def initialize(value:, success:, error: nil)
      @value = value
      @success = success
      @error = error
      freeze
    end

    def success?
      @success
    end

    def failure?
      !@success
    end
  end
end
