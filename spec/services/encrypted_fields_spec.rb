require "rails_helper"

RSpec.describe EncryptedFields do
  describe ".models" do
    it "returns every model by default" do
      expect(described_class.models("").map(&:name)).to eq(described_class::MODEL_NAMES)
    end

    it "returns the named model" do
      expect(described_class.models("Referee")).to eq([Referee])
    end

    it "rejects an unknown model" do
      expect { described_class.models("Vacancy") }.to raise_error(ArgumentError, /Unknown model Vacancy/)
    end
  end
end
