# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CsvPipeline::Rules do
  describe CsvPipeline::Rules::NormalizeEmail do
    subject(:rule) { described_class.new }

    it 'downcases' do
      expect(rule.apply('ALICE@X.COM').value).to eq('alice@x.com')
    end

    it 'strips surrounding whitespace' do
      expect(rule.apply('  alice@x.com  ').value).to eq('alice@x.com')
    end

    it 'passes nil through untouched so a Presence rule can flag it' do
      expect(rule.apply(nil).value).to be_nil
    end

    it "always succeeds (it's a transformation)" do
      expect(rule.apply('anything')).to be_success
    end
  end

  describe CsvPipeline::Rules::DefaultValue do
    it 'replaces nil with the default' do
      expect(described_class.new('empty').apply(nil).value).to eq('empty')
    end

    it 'replaces blank strings with the default' do
      expect(described_class.new('empty').apply('   ').value).to eq('empty')
    end

    it 'leaves non-blank values alone' do
      expect(described_class.new('empty').apply('hello').value).to eq('hello')
    end

    it 'is configurable per instance' do
      expect(described_class.new('N/A').apply(nil).value).to eq('N/A')
    end

    it 'treats zero as a non-blank value' do
      expect(described_class.new('empty').apply(0).value).to eq(0)
    end
  end

  describe CsvPipeline::Rules::Presence do
    subject(:rule) { described_class.new }

    it 'fails on nil' do
      expect(rule.apply(nil)).to be_failure
    end

    it 'fails on blank strings' do
      expect(rule.apply('   ')).to be_failure
    end

    it 'passes on non-blank values' do
      expect(rule.apply('hello')).to be_success
    end

    it 'uses a clear error message' do
      expect(rule.apply(nil).error).to eq('must be present')
    end

    it 'passes the value through on failure so subsequent rules can run' do
      expect(rule.apply(nil).value).to be_nil
    end
  end

  describe CsvPipeline::Rules::Format do
    let(:digits_only) { described_class.new(/\A\d+\z/, message: 'must be digits') }

    it 'succeeds when the value matches' do
      expect(digits_only.apply('12345')).to be_success
    end

    it "fails when the value doesn't match" do
      expect(digits_only.apply('12a45')).to be_failure
    end

    it 'uses the supplied message' do
      expect(digits_only.apply('nope').error).to eq('must be digits')
    end

    it 'fails on nil rather than crashing' do
      expect { digits_only.apply(nil) }.not_to raise_error
      expect(digits_only.apply(nil)).to be_failure
    end

    it 'falls back to a generic message when none is provided' do
      generic = described_class.new(/\Ax\z/)
      expect(generic.apply('y').error).to eq('does not match required format')
    end
  end

  describe CsvPipeline::Rules::EmailFormat do
    subject(:rule) { described_class.new }

    %w[alice@example.com a.b+c@sub.example.co.uk first.last@example.io].each do |email|
      it 'accepts #{email}' do
        expect(rule.apply(email)).to be_success
      end
    end

    %w[no-at-sign foo@bar foo@@bar.com foo @bar.com].each do |email|
      it 'rejects #{email.inspect}' do
        expect(rule.apply(email)).to be_failure
      end
    end

    it 'rejects nil with a clear message' do
      expect(rule.apply(nil).error).to eq('is not a valid email')
    end

    it 'accepts a custom pattern when needed' do
      strict = described_class.new(pattern: /\A[a-z]+@example\.com\z/)
      expect(strict.apply('alice@example.com')).to be_success
      expect(strict.apply('alice@other.com')).to be_failure
    end
  end

  describe CsvPipeline::Rules::Strip do
    subject(:rule) { described_class.new }

    it 'strips surrounding whitespace' do
      expect(rule.apply('  hi  ').value).to eq('hi')
    end

    it 'leaves non-string values alone' do
      expect(rule.apply(42).value).to eq(42)
    end

    it 'handles nil safely' do
      expect(rule.apply(nil).value).to be_nil
    end
  end
end
