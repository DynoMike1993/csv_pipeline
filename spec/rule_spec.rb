# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CsvPipeline::Rule do
  describe 'the base class' do
    it "raises NotImplementedError when #apply isn't overridden" do
      expect { described_class.new.apply('x') }.to raise_error(NotImplementedError)
    end
  end

  describe CsvPipeline::Rule::Transformation do
    it 'wraps the result of #transform in a successful Result' do
      doubler = Class.new(described_class) do
        def transform(value)
          value * 2
        end
      end.new

      result = doubler.apply(3)

      expect(result).to be_success
      expect(result.value).to eq(6)
    end

    it "raises when subclass doesn't implement #transform" do
      rule = Class.new(described_class).new
      expect { rule.apply('x') }.to raise_error(NotImplementedError)
    end
  end

  describe CsvPipeline::Rule::Validation do
    let(:non_empty) do
      Class.new(described_class) do
        def valid?(value)
          !value.nil? && !value.empty?
        end
        def error_message(_value)
          'cannot be blank'
        end
      end
    end

    it 'returns success with the unchanged value when valid' do
      result = non_empty.new.apply('hello')

      expect(result).to be_success
      expect(result.value).to eq('hello')
    end

    it 'returns failure with the error message when invalid' do
      result = non_empty.new.apply('')

      expect(result).to be_failure
      expect(result.error).to eq('cannot be blank')
    end

    it 'preserves the original value on failure so later rules still see it' do
      result = non_empty.new.apply('')

      expect(result.value).to eq('')
    end

    it 'uses a default error message when subclass omits one' do
      bare = Class.new(described_class) do
        def valid?(_value)
          false
        end
      end.new

      expect(bare.apply('x').error).to eq('validation failed')
    end
  end

  describe 'duck typing' do
    it 'accepts any object that responds to #apply' do
      plain = Object.new
      def plain.apply(value)
        CsvPipeline::Result.success(value.to_s.upcase)
      end

      pipeline = CsvPipeline::Pipeline.new(:foo)
      pipeline.add(plain)

      value, errors = pipeline.call('hi', row: {})

      expect(value).to eq('HI')
      expect(errors).to be_empty
    end
  end
end
