# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CsvPipeline::Result do
  describe '.success' do
    it 'wraps a value as a successful result' do
      result = described_class.success('hello')

      expect(result).to be_success
      expect(result).not_to be_failure
      expect(result.value).to eq('hello')
      expect(result.error).to be_nil
    end

    it 'accepts nil values' do
      result = described_class.success(nil)

      expect(result).to be_success
      expect(result.value).to be_nil
    end
  end

  describe '.failure' do
    it 'wraps an error message' do
      result = described_class.failure('oh no')

      expect(result).to be_failure
      expect(result).not_to be_success
      expect(result.error).to eq('oh no')
    end

    it 'preserves the value alongside the error so the pipeline can continue' do
      result = described_class.failure('oh no', value: 'still here')

      expect(result.value).to eq('still here')
      expect(result.error).to eq('oh no')
    end
  end

  it 'is frozen after construction' do
    expect(described_class.success('x')).to be_frozen
  end
end
