require "rails_helper"

RSpec.describe Gias::ImportSchoolsAndLocalAuthorities do
  subject { described_class }

  describe "#call" do
    let(:csv) { File.read(test_file_path) }
    let(:datestring) { Time.current.strftime("%Y%m%d") }
    let(:example_school) { School.find_by(urn: "100000") }
    let(:test_file_path) { Rails.root.join("spec/fixtures/example_schools_data.csv") }

    let(:local_authority1) { SchoolGroup.find_by(local_authority_code: "201") }
    let(:local_authority2) { SchoolGroup.find_by(local_authority_code: "202") }
    let!(:non_gias_school) { create(:school, urn: "123456").tap { |s| s.update_columns(updated_at: 2.months.ago) } }

    before do
      stub_request(
        :get,
        "https://ea-edubase-api-prod.azurewebsites.net/edubase/downloads/public/edubasealldata#{datestring}.csv",
      ).to_return(body: csv)
    end

    it "discards old records not in GIAS" do
      subject.call
      expect(non_gias_school.reload).to be_discarded
    end

    it "creates non-discarded Schools" do
      expect { subject.call }.to change { School.kept.count }.by 15
    end

    describe "further education colleges" do
      it "imports open further education colleges" do
        subject.call
        %w[130467 130525 133053].each do |urn|
          college = School.find_by!(urn: urn)
          expect(college).to be_kept
          expect(college).to be_fe_college
          expect(School.colleges).to include(college)
        end
      end

      it "discards closed further education colleges" do
        subject.call
        expect(School.find_by!(urn: "131095")).to be_discarded
      end

      it "restores a previously discarded open further education college" do
        create(:school, urn: "130525", school_type: School::COLLEGE_SCHOOL_TYPE,
                        detailed_school_type: School::FE_DETAILED_SCHOOL_TYPE).discard
        subject.call
        expect(School.find_by!(urn: "130525")).to be_kept
      end
    end

    it "creates SchoolGroups" do
      expect { subject.call }.to change(SchoolGroup, :count).by 11
    end

    it "creates SchoolGroupMemberships" do
      expect { subject.call }.to change(SchoolGroupMembership, :count).by 19
    end

    it "links the correct schools and local authorities" do
      subject.call
      expect(local_authority1.schools).to include(School.find_by(urn: "100000"))
      expect(local_authority1.schools).to include(School.find_by(urn: "100001"))
      expect(local_authority1.schools).to include(School.find_by(urn: "100002"))
      expect(local_authority1.schools).to include(School.find_by(urn: "100003"))
      expect(local_authority2.schools).to include(School.find_by(urn: "100004"))
      expect(local_authority2.schools).to include(School.find_by(urn: "100005"))
      expect(local_authority2.schools).to include(School.find_by(urn: "100006"))
      expect(local_authority2.schools).to include(School.find_by(urn: "100007"))
      expect(local_authority2.schools).to include(School.find_by(urn: "100008"))
    end

    it "stores the expected attributes and geolocation" do
      subject.call
      expect(example_school).not_to be_blank
      expect(example_school.gias_data).not_to be_blank
      expect(example_school.county).to be_nil
      expect(example_school.detailed_school_type).to eq("Voluntary aided school")
      expect(example_school.establishment_status).to eq("Open")
      expect(example_school.local_authority_within).to eq("City of London")
      expect(example_school.name).to eq("Sir John Cass's Foundation Primary School")
      expect(example_school.phase).to eq("primary")
      expect(example_school.region).to eq("London")
      expect(example_school.school_type).to eq("Local authority maintained schools")
      expect(example_school.url).to eq("http://www.sirjohncassprimary.org")
      expect(example_school.geopoint.lat).to be_within(0.0001).of(51.51396894535262)
      expect(example_school.geopoint.lon).to be_within(0.0001).of(-0.07751626505544208)
      expect(example_school.uk_geopoint.x).to be_within(0.0001).of(533_498)
      expect(example_school.uk_geopoint.y).to be_within(0.0001).of(181_201)
    end

    context "when importing over an invalid email address" do
      let(:academy) { School.find_by!(urn: "105135") }

      before do
        build(:school, urn: "105135", name: "Old School", email: "nothing").save!(validate: false)
      end

      it "imports" do
        expect { subject.call }.to change { academy.reload.name }.to "St Paul's Academy"
      end
    end

    context "when the CSV contains smart-quotes using Windows 1252 encoding" do
      before do
        stub_request(
          :get,
          "https://ea-edubase-api-prod.azurewebsites.net/edubase/downloads/public/edubasealldata#{datestring}.csv",
        ).to_return(body:
                        "URN,EstablishmentName,EstablishmentTypeGroup (code)," \
                          "NumberOfPupils,SchoolCapacity,TrustSchoolFlag (code),Trusts (code)," \
                          "EstablishmentTypeGroup (name),TypeOfEstablishment (name)," \
                          "ReligiousCharacter (name),EstablishmentStatus (name),County (name),LA (name)," \
                          "StatutoryHighAge,StatutoryLowAge,GOR (name),PhaseOfEducation (code),UKPRN," \
                          "SchoolWebsite,Street," \
                          "Town,Postcode\n" \
                          "100000,St John\x92s School,999," \
                          "27,34,5,4," \
                          "Independent schools,Other independent school," \
                          "None,Open,Hampshire,," \
                          "11,7,Region,0,11111," \
                          "http://test.com,?,?,?")
      end

      it "converts the file to UTF-8" do
        subject.call
        expect(example_school.name).to eq("St John’s School")
      end
    end

    context "when the CSV contains invalid type data" do
      before do
        stub_request(
          :get,
          "https://ea-edubase-api-prod.azurewebsites.net/edubase/downloads/public/edubasealldata#{datestring}.csv",
        ).to_return(body:
                        "URN,EstablishmentName,EstablishmentTypeGroup (code)," \
                          "NumberOfPupils,SchoolCapacity,TrustSchoolFlag (code),Trusts (code)," \
                          "EstablishmentTypeGroup (name),TypeOfEstablishment (name)," \
                          "ReligiousCharacter (name),EstablishmentStatus (name),County (name),LA (name)," \
                          "StatutoryHighAge,StatutoryLowAge,GOR (name),PhaseOfEducation (code),UKPRN," \
                          "SchoolWebsite,Street," \
                          "Town,Postcode\n" \
                          "100000,St John\x92s School,999," \
                          "27,34,5,4," \
                          "Invalid school type,Other independent school," \
                            "None,Open,Hampshire,," \
                            "11,7,Region,0,11111," \
                          "http://test.com,?,?,?")
      end

      it "doesnt import" do
        expect { subject.call }.to raise_error Gias::ImportSchoolsAndLocalAuthorities::ImportFailure
      end
    end

    context "when the CSV contains an incomplete school website URL" do
      it "is converted to include the protocol" do
        stub_request(
          :get,
          "https://ea-edubase-api-prod.azurewebsites.net/edubase/downloads/public/edubasealldata#{datestring}.csv",
        ).to_return(body:
                        "URN,EstablishmentName,EstablishmentTypeGroup (code)," \
                          "EstablishmentTypeGroup (name),TypeOfEstablishment (name)," \
                          "NumberOfPupils,SchoolCapacity,TrustSchoolFlag (code),Trusts (code)," \
                          "ReligiousCharacter (name),EstablishmentStatus (name),County (name),LA (name)," \
                          "StatutoryHighAge,StatutoryLowAge,GOR (name),PhaseOfEducation (code),UKPRN," \
                          "SchoolWebsite,Street," \
                          "Town,Postcode\n" \
                          "100000,St John\x92s School,999," \
                          "Independent schools,Other independent school," \
                          "27,34,5,4," \
                          "None,Open,Hampshire,," \
                            "11,7,Region,0,11111," \
                          "test.com,?,?,?")
        subject.call
        expect(example_school.url).to eq("http://test.com")
      end

      it "does not return a value if the website is not set" do
        stub_request(
          :get,
          "https://ea-edubase-api-prod.azurewebsites.net/edubase/downloads/public/edubasealldata#{datestring}.csv",
        ).to_return(body:
                        "URN,EstablishmentName,EstablishmentTypeGroup (code)," \
                          "EstablishmentTypeGroup (name),TypeOfEstablishment (name)," \
                          "NumberOfPupils,SchoolCapacity,TrustSchoolFlag (code),Trusts (code)," \
                          "ReligiousCharacter (name),EstablishmentStatus (name),County (name),LA (name)," \
                          "StatutoryHighAge,StatutoryLowAge,GOR (name),PhaseOfEducation (code),UKPRN," \
                          "SchoolWebsite,Street," \
                          "Town,Postcode\n" \
                          "100000,St John\x92s School,999," \
                          "Independent schools,Other independent school," \
                          "27,34,5,4," \
                            "None,Open,Hampshire,," \
                            "11,7,Region,0,11111," \
                          ",?,?,?")
        subject.call
        expect(example_school.url).to be_nil
      end
    end
  end
end
