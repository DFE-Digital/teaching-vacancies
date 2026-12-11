require "rails_helper"

RSpec.describe StepProcess do
  subject { described_class.new(current_step, step_groups) }

  let(:current_step) { :two }
  let(:step_groups) do
    {
      alpha: { one: true },
      beta: { two: true, three: true, seven: false, eight: false },
      gamma: nil,
      delta: { four: true, nine: false, five: true, six: true, ten: false },
      epsilon: {},
    }
  end

  describe "#step_groups" do
    it "excludes step groups without steps" do
      expect(subject.step_groups).to eq({
        alpha: %i[one],
        beta: %i[two three],
        delta: %i[four five six],
      })
    end
  end

  describe "#all_steps" do
    it "returns a hash of all steps with values, preserving key order" do
      expect(subject.all_steps).to eq({
        one: true, two: true, three: true, seven: false, eight: false, four: true, nine: false, five: true, six: true, ten: false
      })
      expect(subject.all_steps.keys).to eq(%i[one two three seven eight four nine five six ten])
    end
  end

  describe "#steps" do
    it "returns all the steps in order" do
      expect(subject.steps).to eq(%i[one two three four five six])
    end
  end

  describe "#next_step" do
    it "returns the next step" do
      expect(subject.next_step).to eq(:three)
    end

    context "when on the last step" do
      let(:current_step) { :six }

      it "returns nil" do
        expect(subject.next_step).to be_nil
      end
    end
  end

  describe "#previous_step" do
    it "returns the previous step" do
      expect(subject.previous_step).to eq(:one)
    end

    context "when on the first step" do
      let(:current_step) { :one }

      it "returns nil" do
        expect(subject.previous_step).to be_nil
      end
    end
  end
end
