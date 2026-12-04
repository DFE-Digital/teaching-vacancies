require "rails_helper"

RSpec.describe "vacancies/show" do
  before do
    create(:location_polygon, name: "hertfordshire")

    allow(view).to receive_messages(current_jobseeker: jobseeker)
    assign :vacancy, vacancy.decorate
    use_ab_test jobseeker, :trn_on_apply, :apply if jobseeker.present?

    render
  end

  let(:school) { build_stubbed(:school) }

  describe "job expiry" do
    let(:jobseeker) { nil }

    context "when the vacancy has expired" do
      let(:vacancy) { build_stubbed(:vacancy, :expired, organisations: [school]) }

      it "shows warnings that the post has expired" do
        expect(rendered).to have_content("EXPIRED")
        expect(rendered).to have_content("This job expired on #{format_date(vacancy.expires_at, :date_only)}")
      end
    end

    context "when the vacancy has not expired" do
      let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }

      it "does not show warnings that the post has expired" do
        expect(rendered).to have_no_content("EXPIRED")
        expect(rendered).to have_no_content("This job expired on")
      end
    end
  end

  describe "job location heading" do
    let(:jobseeker) { nil }
    let(:college) { create(:college) }
    let(:vacancy) { create(:vacancy, organisations: [college], campuses: [create(:campus, organisation: college)]) }

    it "says the job is at multiple locations when it is at the main site and a campus" do
      expect(rendered).to have_content(I18n.t("organisations.locations.at_multiple_schools", school_type: "College"))
    end

    it "lists every location as text" do
      expect(rendered).to have_css("h3", text: I18n.t("vacancies.listing.job_locations"))
      expect(rendered).to have_css("li", text: vacancy.campuses.first.name_and_address)
      expect(rendered).to have_css("li", text: college.name)
    end
  end

  describe "quick apply tags" do
    let(:jobseeker) { nil }

    context "with a quick apply vacancy" do
      let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }

      it "has a tag on jobs that allow to apply through Teaching Vacancies" do
        expect(rendered).to have_css("strong.govuk-tag--green", text: I18n.t("vacancies.listing.enable_job_applications_tag"))
      end

      it "has an application button in the banner" do
        expect(rendered).to have_css(
          "form[action='#{start_jobseekers_job_job_application_path(vacancy.id)}'] button.govuk-button",
          text: I18n.t("jobseekers.job_applications.banner_links.apply"),
        )
      end
    end

    context "with a website vacancy" do
      let(:vacancy) { build_stubbed(:vacancy, :apply_via_website, organisations: [school]) }

      it "does not have a tag on jobs that don't allow to apply through Teaching Vacancies" do
        expect(rendered).to have_no_css("strong.govuk-tag--green", text: I18n.t("vacancies.listing.enable_job_applications_tag"))
      end

      it "has an application link" do
        expect(rendered).to have_link I18n.t("jobs.view_advert.school"), href: apply_job_path(vacancy)
      end
    end
  end

  describe "job posting metadata" do
    let(:jobseeker) { nil }
    let(:json_ld) { JSON.parse(rendered.html.css("script.jobref").inner_text, symbolize_names: true) }
    let(:vacancy) { build_stubbed(:vacancy, hourly_rate: hourly_rate, salary: salary) }

    context "with hourly rate" do
      let(:hourly_rate) { 25 }
      let(:salary) { "27000" }

      it "has hourly rate as salary" do
        expect(json_ld.fetch(:baseSalary)).to eq({ :@type => "MonetaryAmount", :currency => "GBP", :value => { :@type => "QuantitativeValue", :unitText => "HOUR", :value => "25" } })
      end
    end

    context "without hourly rate" do
      let(:hourly_rate) { nil }
      let(:salary) { "27000" }

      it "has salary instead" do
        expect(json_ld.fetch(:baseSalary)).to eq({ :@type => "MonetaryAmount", :currency => "GBP", :value => { :@type => "QuantitativeValue", :unitText => "YEAR", :value => "27000" } })
      end
    end

    context "without money" do
      let(:hourly_rate) { nil }
      let(:salary) { nil }

      it "has no salary" do
        expect(json_ld.key?(:baseSalary)).to be(false)
      end
    end
  end

  describe "personal statement help" do
    let(:jobseeker) { nil }

    context "when vacancy is ect_suitable but does not have enable_job_applications" do
      let(:vacancy) { build_stubbed(:vacancy, ect_status: :ect_suitable, enable_job_applications: false) }

      it "renders the personal statement help section" do
        expect(rendered).to have_css(".sidebar-info-box")
        expect(rendered).to have_content(I18n.t("jobs.personal_statement_help.heading"))
      end
    end

    context "when vacancy has enable_job_applications but is not ect_suitable" do
      let(:vacancy) { build_stubbed(:vacancy, ect_status: :ect_unsuitable, enable_job_applications: true) }

      it "renders the personal statement help section" do
        expect(rendered).to have_css(".sidebar-info-box")
        expect(rendered).to have_content(I18n.t("jobs.personal_statement_help.heading"))
      end
    end

    context "when vacancy is ect_suitable and has enable_job_applications" do
      let(:vacancy) { build_stubbed(:vacancy, ect_status: :ect_suitable, enable_job_applications: true) }

      it "renders the personal statement help section" do
        expect(rendered).to have_css(".sidebar-info-box")
        expect(rendered).to have_content(I18n.t("jobs.personal_statement_help.heading"))
      end
    end

    context "when vacancy is not ect_suitable and does not have enable_job_applications" do
      let(:vacancy) { build_stubbed(:vacancy, ect_status: :ect_unsuitable, enable_job_applications: false) }

      it "does not render the personal statement help section" do
        expect(rendered).to have_no_css(".sidebar-info-box")
        expect(rendered).to have_no_content(I18n.t("jobs.personal_statement_help.heading"))
      end
    end
  end

  describe "Jobseekers can apply for a vacancy" do
    context "with a website vacancy" do
      let(:expected_link) { I18n.t("jobs.view_advert.school", href: "http://www.google.com") }
      let(:jobseeker) { nil }

      context "with a published vacancy" do
        let(:vacancy) do
          build_stubbed(:vacancy, :apply_via_website,
                        application_link: "www.google.com", organisations: [build(:school)])
        end

        it "has an application link" do
          expect(rendered).to have_link(expected_link)
        end

        it "has an application link in the banner" do
          expect(rendered).to have_link(
            I18n.t("jobs.view_advert.banner"),
            href: apply_job_path(vacancy),
            class: "govuk-button",
          )
        end
      end

      context "with a college vacancy" do
        let(:expected_link) { I18n.t("jobs.view_advert.college", href: "http://www.google.com") }
        let(:vacancy) do
          build_stubbed(:vacancy, :apply_via_website,
                        application_link: "www.google.com", organisations: [build(:college)])
        end

        it "uses college wording for the application link" do
          expect(rendered).to have_link(expected_link)
        end
      end

      context "with an expired vacancy" do
        let(:vacancy) do
          build_stubbed(:vacancy, :expired, :apply_via_website,
                        application_link: "www.google.com", organisations: [build(:school)])
        end

        it "does not have an application link" do
          expect(rendered).to have_no_link(expected_link)
          expect(rendered).to have_no_link(
            I18n.t("jobseekers.job_applications.banner_links.apply"),
            href: apply_job_path(vacancy),
          )
        end
      end
    end

    context "with a download form vacancy" do
      let(:vacancy) do
        create(:vacancy, :with_application_form,
               organisations: [build(:school)])
      end
      let(:jobseeker) { nil }
      let(:expected_content) { "Download an application form" }

      it "apply link can only be found after login" do
        expect(rendered).to have_no_content(expected_content)
      end

      context "when signed in" do
        let(:jobseeker) { build_stubbed(:jobseeker) }

        it "apply link can only be found after login" do
          expect(rendered).to have_content(expected_content)
        end
      end
    end
  end

  describe "Viewing a vacancy" do
    let(:jobseeker) { nil }
    let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }

    context "when a school has geocoding" do
      let(:school) { build_stubbed(:school, geopoint: "POINT(51.4788757883318 0.0253328559417984)") }

      it "displays a map" do
        expect(rendered).to have_css("div#map")
      end
    end

    context "when a school has no geocoding" do
      let(:school) { build_stubbed(:school, geopoint: nil) }

      it "does not display a map" do
        expect(rendered).to have_no_css("div#map")
      end
    end
  end

  describe "location text" do
    let(:jobseeker) { nil }
    let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }

    context "with a school" do
      let(:school) { build_stubbed(:school, town: "St Albans", county: "Hertfordshire") }

      it "has school wording" do
        expect(rendered).to have_content("School location")
        expect(rendered).to have_content("Find more school jobs")
      end
    end

    context "with an FE college" do
      let(:school) { build_stubbed(:college, town: "St Albans", county: "Hertfordshire") }

      it "has college wording" do
        expect(rendered).to have_content("College location")
        expect(rendered).to have_content("Find more college jobs")
      end
    end
  end

  # Please notify performance analyst (currently Johnathan Chambers) if you change this test
  # as it reflects the binding between the application and the Floodlight tags in GA
  describe "floodlight tags" do
    describe "Apply Button" do
      let(:vacancy) { build_stubbed(:vacancy) }
      let(:jobseeker) { nil }

      it "has the correct text" do
        expect(rendered).to have_content("Apply for this job")
      end
    end

    describe "View advert on school website" do
      let(:vacancy) { build_stubbed(:vacancy, :apply_via_website) }
      let(:jobseeker) { nil }

      it "has the correct text" do
        expect(rendered).to have_content("View advert on school website (opens in new tab)")
      end
    end

    describe "View advert on college website" do
      let(:vacancy) { build_stubbed(:vacancy, :apply_via_website, organisations: [build(:college)]) }
      let(:jobseeker) { nil }

      it "has the correct text" do
        expect(rendered).to have_content("View advert on college website (opens in new tab)")
      end
    end

    describe "Download an application form" do
      let(:vacancy) { create(:vacancy, :with_application_form) }
      let(:jobseeker) { build_stubbed(:jobseeker) }

      it "has the correct text" do
        expect(rendered).to have_content("Download an application form - ")
      end
    end

    describe "View advert on external website" do
      let(:vacancy) { build_stubbed(:external_vacancy) }
      let(:jobseeker) { nil }

      it "has the correct text" do
        expect(rendered).to have_content("View advert on external website (opens in new tab)")
      end
    end

    describe "External college notice" do
      let(:vacancy) { build_stubbed(:external_vacancy, organisations: [build(:college)]) }
      let(:jobseeker) { nil }

      it "uses college wording" do
        expect(rendered).to have_content("This college accepts applications through their own website")
      end
    end
  end

  context "when a school has geocoding" do
    let(:jobseeker) { nil }
    let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }

    let(:school) { build_stubbed(:school, geopoint: "POINT(51.4788757883318 0.0253328559417984)") }

    it "displays a map" do
      expect(rendered).to have_css("div#map")
    end
  end

  context "when a school has no geocoding" do
    let(:jobseeker) { nil }
    let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }
    let(:school) { build_stubbed(:school, geopoint: nil) }

    it "does not display a map" do
      expect(rendered).to have_no_css("div#map")
    end
  end
end
