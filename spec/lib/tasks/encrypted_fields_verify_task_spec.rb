require "rails_helper"

RSpec.describe "encrypted_fields:verify" do
  let(:task_path) { "lib/tasks/encrypted_fields" }
  let(:arguments) { Rake::TaskArguments.new([:model], %w[Referee]) }
  let!(:referee) { create(:referee) }

  # rubocop:disable RSpec/NamedSubject
  it "reports success" do
    expect { subject.execute(arguments) }.to output(/Referee: checked=1 mismatched_fields=0/).to_stdout
  end

  it "fails on a mismatch or a record it cannot decrypt" do
    other = create(:referee)
    other.update_columns(name_plaintext: nil)
    Referee.where(id: referee.id).update_all(name_ciphertext: referee.name_ciphertext.reverse)

    expect { subject.execute(arguments) }
      .to raise_error(SystemExit)
      .and output(/name: 1 mismatched.*could not decrypt ids: #{referee.id}/m).to_stdout
      .and output(/Verification failed/).to_stderr
  end
  # rubocop:enable RSpec/NamedSubject
end
