# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CsvPipeline::Pipeline do
  let(:upcaser) do
    Class.new(CsvPipeline::Rule::Transformation) do
      def transform(value)
          value.to_s.upcase
        end
    end.new
  end

  let(:non_empty) do
    Class.new(CsvPipeline::Rule::Validation) do
      def valid?(value)
          !value.nil? && !value.to_s.empty?
        end
      def error_message(_value)
          'must not be blank'
        end
    end.new
  end

  describe '#add' do
    let(:pipeline) { described_class.new(:foo) }

    it 'returns self so calls can be chained' do
      expect(pipeline.add(upcaser)).to be(pipeline)
    end

    it 'supports << as an alias' do
      pipeline << upcaser

      value, _ = pipeline.call('hi', row: {})
      expect(value).to eq('HI')
    end

    it "rejects objects that don't respond to #apply" do
      expect { pipeline.add('not a rule') }.to raise_error(ArgumentError, /respond to #apply/)
    end

    it 'accepts a block as a transformation' do
      pipeline.add { |value, _| value.to_s.reverse }

      value, _ = pipeline.call('abc', row: {})
      expect(value).to eq('cba')
    end

    it 'raises when given both a rule and a block' do
      expect { pipeline.add(upcaser) { |v, _| v } }.to raise_error(ArgumentError, /not both/)
    end
  end

  describe '#call' do
    it 'applies rules in the order they were added' do
      pipeline = described_class.new(:foo)
      pipeline.add { |v, _| "#{v}-1" }
      pipeline.add { |v, _| "#{v}-2" }
      pipeline.add { |v, _| "#{v}-3" }

      value, _ = pipeline.call('start', row: {})
      expect(value).to eq('start-1-2-3')
    end

    it "passes the previous rule's output as the next rule's input" do
      pipeline = described_class.new(:foo)
      pipeline.add(upcaser)
      pipeline.add { |v, _| v + '!' }

      value, _ = pipeline.call('hi', row: {})
      expect(value).to eq('HI!')
    end

    it 'collects errors from every failing rule rather than stopping' do
      always_fails = Class.new(CsvPipeline::Rule::Validation) do
        def valid?(_v)
          false
        end
        def error_message(_v)
          'nope'
        end
      end.new

      pipeline = described_class.new(:foo)
      pipeline.add(always_fails)
      pipeline.add(always_fails)
      pipeline.add(always_fails)

      _, errors = pipeline.call('anything', row: {})
      expect(errors.size).to eq(3)
      expect(errors.map { |e| e[:message] }).to all(eq('nope'))
    end

    it 'continues running transformations after a validation fails' do
      pipeline = described_class.new(:foo)
      pipeline.add(non_empty)         # fails on ""
      pipeline.add { |_v, _| 'recovered' }

      value, errors = pipeline.call('', row: {})
      expect(value).to eq('recovered')
      expect(errors.size).to eq(1)
    end

    it "tags errors with the field name and the rule's class" do
      pipeline = described_class.new(:age)
      pipeline.add(non_empty)

      _, errors = pipeline.call('', row: {})
      expect(errors.first).to include(field: :age, message: 'must not be blank')
      expect(errors.first[:rule]).to be_a(String)
    end

    it 'returns an empty error array when every rule passes' do
      pipeline = described_class.new(:foo)
      pipeline.add(upcaser)
      pipeline.add(non_empty)

      _, errors = pipeline.call('hello', row: {})
      expect(errors).to be_empty
    end

    it 'handles a pipeline with no rules as a passthrough' do
      pipeline = described_class.new(:foo)

      value, errors = pipeline.call('untouched', row: {})
      expect(value).to eq('untouched')
      expect(errors).to be_empty
    end
  end
end
