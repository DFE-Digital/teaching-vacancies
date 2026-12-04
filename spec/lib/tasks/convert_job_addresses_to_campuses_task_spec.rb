require "rails_helper"

RSpec.describe "convert_job_addresses_to_campuses" do
  let(:task_path) { "lib/tasks/convert_job_addresses_to_campuses" }

  let(:college) { create(:college) }

  before do
    create(:vacancy, organisations: [college], job_address_line1: "10 Campus Road", job_address_town: "Brighton", job_address_postcode: "BN1 1AA")
    create(:vacancy, organisations: [college])
  end

  # rubocop:disable-next RSpec/NamedSubject
  it "converts job addresses into campuses" do
    expect { subject.execute }.to change(Campus, :count).by(1)
    expect(Vacancy.where.not(job_address_line1: nil)).to be_empty
  end
end
