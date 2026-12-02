require "rails_helper"

RSpec.describe VacanciesHelper do
  describe "#search_summary_text" do
    subject { helper.search_summary_text(vacancies_search) }

    let(:vacancies_search) { instance_double(Search::VacancySearch, keyword:, location:, radius:, organisation_slug:) }
    let(:keyword) { "maths" }
    let(:location) { "Leeds" }
    let(:radius) { "10" }
    let(:organisation_slug) { nil }

    it { is_expected.to eq("maths · Leeds · within 10 miles") }

    context "when the radius is 1 mile" do
      let(:radius) { "1" }

      it { is_expected.to eq("maths · Leeds · within 1 mile") }
    end

    context "when searching this area only" do
      let(:radius) { "0" }

      it { is_expected.to eq("maths · Leeds") }
    end

    context "when there is no keyword" do
      let(:keyword) { "" }

      it { is_expected.to eq("Leeds · within 10 miles") }
    end

    context "when searching an organisation's jobs" do
      let(:organisation_slug) { "a-school" }

      it { is_expected.to eq("maths") }
    end

    context "when there is no keyword or location" do
      let(:keyword) { nil }
      let(:location) { nil }

      it { is_expected.to be_nil }
    end
  end

  describe "#humanize_array" do
    subject { helper.humanize_array(items) }

    context "when the array is empty" do
      let(:items) { [] }

      it "returns an empty string" do
        expect(subject).to eq("")
      end
    end

    context "when the array contains items" do
      let(:items) { %w[maths science physics] }

      it "returns a humanized list of items" do
        expect(subject).to eq("Maths, Science, Physics")
      end
    end

    context "when the array contains empty or null elements" do
      let(:items) { ["", nil, "maths", "science", "physics"] }

      it "returns a humanized list of items without the empty or null elements" do
        expect(subject).to eq("Maths, Science, Physics")
      end
    end
  end

  describe "#formatted_job_advert" do
    subject { helper.formatted_job_advert(job_advert) }

    context "when the job advert contains HTML markup" do
      let(:job_advert) { "<p>We are hiring.</p>\n<ul>\n<li>Teach</li>\n<li>Mark</li>\n</ul>" }

      it "renders the markup without inserting br tags for newlines between tags" do
        expect(subject).to eq("<p>We are hiring.</p>\n<ul>\n<li>Teach</li>\n<li>Mark</li>\n</ul>")
      end

      it "is html safe" do
        expect(subject).to be_html_safe
      end
    end

    context "when the job advert contains HTML markup with disallowed tags or attributes" do
      let(:job_advert) do
        "<p style=\"color: red\"><span>Apply</span> <strong>now</strong></p>" \
          "<script>alert('x')</script>" \
          "<a href=\"https://example.com\" target=\"_blank\">school website</a>"
      end

      it "strips disallowed tags and attributes but keeps allowed ones" do
        expect(subject).to eq("<p>Apply <strong>now</strong></p>alert('x')<a href=\"https://example.com\" target=\"_blank\">school website</a>")
      end
    end

    context "when the job advert contains an ordered list" do
      let(:job_advert) { "<ol><li>First</li><li>Second</li></ol>" }

      it "strips the ol tag but keeps the list items" do
        expect(subject).to eq("<li>First</li><li>Second</li>")
      end
    end

    context "when the job advert is plain text" do
      let(:job_advert) { "We are hiring.\nApply now.\n\nInterviews next week. 1 < 2" }

      it "converts single newlines to br tags and double newlines to paragraphs" do
        expect(subject).to eq("<p>We are hiring.\n<br />Apply now.</p>\n\n<p>Interviews next week. 1 &lt; 2</p>")
      end

      it "is html safe" do
        expect(subject).to be_html_safe
      end
    end

    context "when the job advert is nil" do
      let(:job_advert) { nil }

      it "returns an empty paragraph" do
        expect(subject).to eq("<p></p>")
      end
    end
  end

  describe "#tag_name" do
    subject { helper.tag_name(vacancy) }

    context "when vacancy is live" do
      let(:vacancy) { build_stubbed(:vacancy, :live) }

      it { is_expected.to eq(:published) }
    end

    context "when vacancy is draft" do
      let(:vacancy) { build_stubbed(:draft_vacancy) }

      it { is_expected.to eq(:draft) }
    end

    context "when vacancy is expired" do
      let(:vacancy) { build_stubbed(:vacancy, :expired) }

      it { is_expected.to eq(:closed) }
    end

    context "when vacancy is pending" do
      let(:vacancy) { build_stubbed(:vacancy, :future_publish) }

      it { is_expected.to eq(:scheduled) }
    end
  end

  describe "#page_title_prefix" do
    subject { helper.page_title_prefix(step_process, form_object) }

    let(:step_process) { double(:step_process, vacancy: vacancy, current_step: :job_title, current_step_group_number: 1) }
    let(:form_object) { double(:form_object, errors: errors) }

    context "when the vacancy is published" do
      let(:vacancy) { build_stubbed(:vacancy) }

      context "when there are errors" do
        let(:errors) { ["test error"] }

        it "returns the correct page title" do
          expect(subject).to eq("Error: Job title - Change job listing - [Section 1 of 4] - Teaching Vacancies - GOV.UK")
        end
      end

      context "when there are no errors" do
        let(:errors) { [] }

        it "returns the correct page title" do
          expect(subject).to eq("Job title - Change job listing - [Section 1 of 4] - Teaching Vacancies - GOV.UK")
        end
      end
    end

    context "when the vacancy is not published" do
      let(:vacancy) { build_stubbed(:draft_vacancy) }

      context "when there are errors" do
        let(:errors) { ["test error"] }

        it "returns the correct page title" do
          expect(subject).to eq("Error: Job title - Create job listing - [Section 1 of 4] - Teaching Vacancies - GOV.UK")
        end
      end

      context "when there are no errors" do
        let(:errors) { [] }

        it "returns the correct page title" do
          expect(subject).to eq("Job title - Create job listing - [Section 1 of 4] - Teaching Vacancies - GOV.UK")
        end
      end
    end
  end

  describe "#review_page_title_prefix" do
    subject { helper.review_page_title_prefix(vacancy) }

    let(:vacancy) { build_stubbed(:draft_vacancy, publish_on: publish_on) }

    context "when publish_on is in the future" do
      let(:publish_on) { 2.days.from_now }

      it "returns the correct page title" do
        expect(subject).to eq("Check details and schedule job listing - Create job listing - Teaching Vacancies - GOV.UK")
      end
    end

    context "when publish_on is not in the future" do
      let(:publish_on) { Date.today }

      it "returns the correct page title" do
        expect(subject).to eq("Check details and publish job listing - Create job listing - Teaching Vacancies - GOV.UK")
      end
    end
  end

  describe "#publishers_show_page_title_prefix" do
    subject { helper.publishers_show_page_title_prefix(vacancy) }

    let(:vacancy) { build_stubbed(:vacancy, job_title: "Test job title") }

    it "returns the correct page title" do
      expect(subject).to eq("Test job title - Teaching Vacancies - GOV.UK")
    end
  end

  describe "#vacancy_address" do
    let(:college) { build_stubbed(:college) }

    context "when a custom job address has been entered" do
      subject { build_stubbed(:vacancy, organisations: [college], job_address_line1: "10 Campus Road", job_address_town: "Brighton", job_address_postcode: "BN1 1AA") }

      it "returns the custom address" do
        expect(vacancy_address(subject)).to eq("10 Campus Road, Brighton, BN1 1AA")
      end
    end

    context "when no custom job address has been entered" do
      subject { build_stubbed(:vacancy, organisations: [college]) }

      it "falls back to the organisation address" do
        expect(vacancy_address(subject)).to eq([college.address, college.town, college.county, college.postcode].compact_blank.join(", "))
      end
    end
  end

  describe "#vacancy_full_job_location" do
    subject { helper.vacancy_full_job_location(vacancy) }

    context "when the vacancy is at 2 schools" do
      let(:school_group) { build_stubbed(:school_group) }
      let(:school) { build_stubbed(:school, name: "Magic School", town: "Cool Town", county: "Orange County", postcode: "SW1A") }
      let(:school2) { build_stubbed(:school, school_groups: [school_group]) }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [school, school2], publisher_organisation: school) }

      it "returns the multiple schools location" do
        expect(subject).to eq("Magic School, Cool Town, Orange County, SW1A and 1 other location")
      end
    end

    context "when the vacancy is at 3 schools" do
      let(:school_group) { build_stubbed(:school_group) }
      let(:school) { build_stubbed(:school, name: "Magic School", town: "Cool Town", county: "Orange County", postcode: "SW1A") }
      let(:next_school) { build_stubbed(:school, school_groups: [school_group]) }
      let(:another_school) { build_stubbed(:school, school_groups: [school_group]) }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [school, next_school, another_school], publisher_organisation: school) }

      it "returns the multiple schools location" do
        expect(subject).to eq("Magic School, Cool Town, Orange County, SW1A and 2 other locations")
      end
    end

    context "when the vacancy is at 1 school" do
      let(:school) { build_stubbed(:school, name: "Magic School", town: "Cool Town", county: "Orange County", postcode: "SW1A") }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }

      it "returns the full location" do
        expect(subject).to eq("#{vacancy.organisation.name}, Cool Town, Orange County, SW1A")
      end
    end

    context "when the vacancy is at an FE college with a custom job address" do
      let(:college) { build_stubbed(:college, name: "City College") }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [college], job_address_line1: "10 Campus Road", job_address_town: "Brighton", job_address_postcode: "BN1 1AA") }

      it "returns the college name with the custom address" do
        expect(subject).to eq("City College, 10 Campus Road, Brighton, BN1 1AA")
      end
    end

    context "when the vacancy is at an FE college without a custom job address" do
      let(:college) { build_stubbed(:college, name: "City College", address: "1 High Street", town: "Brighton", county: "East Sussex", postcode: "BN1 1AA") }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [college]) }

      it "returns the college name with the organisation address" do
        expect(subject).to eq("City College, 1 High Street, Brighton, East Sussex, BN1 1AA")
      end
    end
  end

  describe "#vacancy_job_location" do
    subject { helper.vacancy_job_location(vacancy) }

    context "when the vacancy is at multiple schools" do
      let(:school_group) { build_stubbed(:school_group) }
      let(:school) { build_stubbed(:school, school_groups: [school_group]) }
      let(:school2) { build_stubbed(:school, school_groups: [school_group]) }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [school, school2]) }

      it "returns the multiple schools location" do
        expect(subject).to eq("More than one location, #{vacancy.organisation.name}")
      end
    end

    context "when the vacancy is not at multiple schools" do
      let(:school) { build_stubbed(:school, name: "Magic School", town: "Cool Town", county: "Orange County") }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [school]) }

      it "returns the location without postcode" do
        expect(subject).to eq("Magic School, Cool Town, Orange County")
      end
    end

    context "when the vacancy is at an FE college with a custom job address" do
      let(:college) { build_stubbed(:college, name: "City College") }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [college], job_address_line1: "10 Campus Road", job_address_town: "Brighton", job_address_county: "East Sussex") }

      it "returns the college name with the custom address" do
        expect(subject).to eq("City College, Brighton, East Sussex")
      end
    end

    context "when the vacancy is at an FE college without a custom job address" do
      let(:college) { build_stubbed(:college, name: "City College", address: "1 High Street", town: "Brighton", county: "East Sussex", postcode: "BN1 1AA") }
      let(:vacancy) { build_stubbed(:vacancy, organisations: [college]) }

      it "returns the college name with the organisation address" do
        expect(subject).to eq("City College, Brighton, East Sussex")
      end
    end
  end

  describe "#vacancy_form_type" do
    context "when vacancy uses uploaded form" do
      let(:vacancy) { build_stubbed(:vacancy, :with_uploaded_application_form) }

      it {
        expect(helper.vacancy_form_type(vacancy)).to eq(
          t("publishers.vacancies.application_form_type.uploaded_document"),
        )
      }
    end

    context "when job applications are enabled" do
      context "when religion_type is catholic" do
        let(:vacancy) { build_stubbed(:vacancy, religion_type: :catholic) }

        it {
          expect(helper.vacancy_form_type(vacancy)).to eq(
            t("publishers.vacancies.application_form_type.catholic"),
          )
        }
      end

      context "when religion_type is other_religion" do
        let(:vacancy) { build_stubbed(:vacancy, religion_type: :other_religion) }

        it {
          expect(helper.vacancy_form_type(vacancy)).to eq(
            t("publishers.vacancies.application_form_type.other_religion"),
          )
        }
      end

      context "when religion_type is no_religion" do
        let(:vacancy) { build_stubbed(:vacancy, religion_type: :no_religion) }

        it {
          expect(helper.vacancy_form_type(vacancy)).to eq(
            t("publishers.vacancies.application_form_type.no_religion"),
          )
        }
      end

      context "when religion_type is nil" do
        let(:vacancy) { build_stubbed(:vacancy, religion_type: nil) }

        it {
          expect(helper.vacancy_form_type(vacancy)).to eq(
            t("publishers.vacancies.application_form_type.no_religion"),
          )
        }
      end
    end

    context "when job applications are not enabled" do
      let(:vacancy) { build_stubbed(:vacancy, :apply_via_website) }

      it {
        expect(helper.vacancy_form_type(vacancy)).to eq(
          t("publishers.vacancies.application_form_type.other"),
        )
      }
    end
  end

  describe "#vacancy_breadcrumbs" do
    subject(:breadcrumbs) { vacancy_breadcrumbs(vacancy).to_a }

    let(:vacancy) { build_stubbed(:vacancy, job_roles: ["teacher"], job_title: "A Job") }
    let(:request) { double("request", host: "example.com", referrer: referrer) }
    let(:referrer) { "http://www.example.com/foo" }
    let(:landing_page) { instance_double(LandingPage, title: "Landing Page", slug: "landing") }

    before do
      allow(helper).to receive(:request).and_return(request)
      allow(LandingPage).to receive(:matching).with(job_roles: %w[teacher]).and_return(landing_page)
    end

    it "has the homepage as its first breadcrumb" do
      expect(breadcrumbs[0].last).to eq(root_path)
    end

    context "when coming from a landing page" do
      it "has the landing page as its second breadcrumb" do
        expect(breadcrumbs[1]).to eq(["Landing Page", landing_page_path("landing")])
      end

      context "when coming from an organisation landing page" do
        let(:organisation_slug) { "organisation-slug" }
        let(:referrer) { organisation_landing_page_url(organisation_landing_page_name: organisation_slug, host: "example.com") }
        let(:organisation_landing_page) { instance_double(OrganisationLandingPage, slug: organisation_slug, name: "Organisation Landing Page") }

        before do
          allow(LandingPage).to receive(:matching).with(job_roles: %w[teacher]).and_return(nil)
          allow(OrganisationLandingPage).to receive(:exists?).with(organisation_slug).and_return(true)
          allow(OrganisationLandingPage).to receive(:[]).with(organisation_slug).and_return(organisation_landing_page)
        end

        it "has the organisation landing page as its second breadcrumb" do
          expect(breadcrumbs[1]).to eq(["Organisation Landing Page", organisation_landing_page_path(organisation_slug)])
        end
      end

      context "when there is no referrer" do
        let(:request) { double("request", host: "example.com", referrer: nil) }

        it "has the homepage as its first breadcrumb" do
          expect(breadcrumbs[0].last).to eq(root_path)
        end

        it "has the landing page as its second breadcrumb" do
          expect(breadcrumbs[1]).to eq(["Landing Page", landing_page_path("landing")])
        end
      end

      context "when the referrer is not a valid URI" do
        let(:request) { double("request", host: "example.com", referrer: "\"") }

        it "has the homepage as its first breadcrumb" do
          expect(breadcrumbs[0].last).to eq(root_path)
        end

        it "has the landing page as its second breadcrumb" do
          expect(breadcrumbs[1]).to eq(["Landing Page", landing_page_path("landing")])
        end
      end
    end

    context "when the user comes from the search page" do
      let(:referrer) { jobs_url(foo: "bar", host: "example.com") }

      it "has the search as its second breadcrumb" do
        expect(breadcrumbs[1]).to eq([t("breadcrumbs.jobs"), referrer])
      end
    end

    context "when there is no landing page" do
      let(:landing_page) { nil }

      it "has the expected parent breadcrumb" do
        expect(breadcrumbs[1]).to eq([t("breadcrumbs.jobs"), jobs_path])
      end

      context "when there is no referrer" do
        let(:request) { double("request", host: "example.com", referrer: nil) }

        it "has the homepage as its first breadcrumb" do
          expect(breadcrumbs[0].last).to eq(root_path)
        end

        it "has the expected parent breadcrumb" do
          expect(breadcrumbs[1]).to eq([t("breadcrumbs.jobs"), jobs_path])
        end
      end

      context "when the referrer is not a valid URI" do
        let(:request) { double("request", host: "example.com", referrer: "\"") }

        it "has the homepage as its first breadcrumb" do
          expect(breadcrumbs[0].last).to eq(root_path)
        end

        it "has the expected parent breadcrumb" do
          expect(breadcrumbs[1]).to eq([t("breadcrumbs.jobs"), jobs_path])
        end
      end
    end
  end

  describe "#vacancy_activity_log_item" do
    subject { vacancy_activity_log_item(attribute, new_value, organisation_type) }
    let(:vacancy) { create(:vacancy, organisations: [school], publisher_organisation: school) }
    let(:school) { create(:school) }
    let(:organisation_type) { organisation_type_basic(vacancy.organisation) }

    context "when the translation requires a count" do
      let(:attribute) { "subjects" }
      let(:new_value) { %w[Maths Science Physics] }

      it "returns the correct pluralised translation" do
        expect(subject).to eq(I18n.t("publishers.activity_log.#{attribute}", new_value: new_value.to_sentence,
                                                                             count: new_value.count))
      end
    end

    context "when the attribute is an array enum" do
      let(:attribute) { "working_patterns" }
      let(:new_value) { [0, 100] }

      it "returns the correct pluralised translation" do
        expect(subject).to eq(I18n.t("publishers.activity_log.#{attribute}", new_value: new_value.to_sentence,
                                                                             count: new_value.count))
      end
    end

    context "when the new value is a date" do
      let(:attribute) { "starts_on" }

      context "when the new value is nil" do
        let(:new_value) { nil }

        it "returns the correct translation" do
          expect(subject).to eq(I18n.t("publishers.activity_log.#{attribute}.deleted"))
        end
      end

      context "when the new value is not nil" do
        let(:new_value) { "2022-08-11T12:00:00.000+01:00" }

        it "returns the correct translation with the date formatted" do
          expect(subject).to eq(I18n.t("publishers.activity_log.#{attribute}.changed", new_value: format_date(new_value.to_date)))
        end
      end
    end

    context "when the attribute is 'other_start_date_details'" do
      let(:attribute) { "other_start_date_details" }

      context "when the new value is nil" do
        let(:new_value) { nil }

        it "returns the correct translation" do
          expect(subject).to eq(I18n.t("publishers.activity_log.#{attribute}.deleted"))
        end
      end

      context "when the new value is not nil" do
        let(:new_value) { "Example start date" }

        it "returns the correct translation" do
          expect(subject).to eq(I18n.t("publishers.activity_log.#{attribute}.changed", new_value: new_value))
        end
      end
    end
  end

  describe "#vacancy_working_patterns" do
    subject { vacancy_working_patterns(vacancy) }
    context "when vacancy does is not a job share" do
      context "when the vacancy does not contain working patterns details" do
        let(:vacancy) { build_stubbed(:vacancy, working_patterns: %w[full_time part_time], working_patterns_details: nil, is_job_share: false) }

        it "returns a summary of the working patterns" do
          expect(subject).to eq("<li>Full time, part time</li>")
        end
      end

      context "when the vacancy contains working patterns details" do
        let(:vacancy) { build_stubbed(:vacancy, working_patterns: %w[full_time part_time], working_patterns_details: "Between 10 and 36 hours", is_job_share: false) }

        it "returns the working patterns with details for each working pattern" do
          expect(subject).to eq("<li>Full time, part time: Between 10 and 36 hours</li>")
        end
      end
    end

    context "when vacancy does is a job share" do
      context "when the vacancy does not contain working patterns details" do
        let(:vacancy) { build_stubbed(:vacancy, working_patterns: %w[full_time part_time], working_patterns_details: nil, is_job_share: true) }

        it "returns a summary of the working patterns" do
          expect(subject).to eq("<li>Full time, part time, open to job share</li>")
        end
      end

      context "when the vacancy contains working patterns details" do
        let(:vacancy) { build_stubbed(:vacancy, working_patterns: %w[full_time part_time], working_patterns_details: "Between 10 and 36 hours", is_job_share: true) }

        it "returns the working patterns with details for each working pattern" do
          expect(subject).to eq("<li>Full time, part time, open to job share: Between 10 and 36 hours</li>")
        end
      end
    end
  end

  describe "#vacancy_review_form_heading_inset_text" do
    subject { helper.vacancy_review_form_heading_inset_text(vacancy, status) }

    context "when the job has been published" do
      let(:vacancy) { create(:vacancy) }
      let(:status) { "published" }

      it "returns the correct text" do
        expect(subject).to eq(t("publishers.vacancies.show.heading_component.inset_text.published", publish_date: format_date(vacancy.publish_on),
                                                                                                    expiry_time: format_time_to_datetime_at(vacancy.expires_at)))
      end
    end

    context "when the job is a draft" do
      context "when the draft has been completed" do
        let(:status) { "complete_draft" }
        let(:vacancy) { build_stubbed(:draft_vacancy) }

        it "returns the correct text" do
          expect(subject).to eq(t("publishers.vacancies.show.heading_component.inset_text.complete_draft"))
        end

        context "when the publish on date is in the future" do
          let(:vacancy) { build_stubbed(:draft_vacancy, publish_on: Date.tomorrow) }

          it "returns the correct text" do
            expect(subject).to eq(t("publishers.vacancies.show.heading_component.inset_text.scheduled_complete_draft"))
          end
        end
      end

      context "when the draft is incomplete" do
        let(:vacancy) { create(:vacancy) }
        let(:status) { "incomplete_draft" }

        it "returns the correct text" do
          expect(subject).to eq(t("publishers.vacancies.show.heading_component.inset_text.incomplete_draft"))
        end
      end

      context "when the job has closed" do
        let(:vacancy) { create(:vacancy, :expired) }
        let(:status) { "closed" }

        it "returns the correct text" do
          expect(subject).to eq(t("publishers.vacancies.show.heading_component.inset_text.closed", publish_date: format_date(vacancy.publish_on),
                                                                                                   expiry_time: format_time_to_datetime_at(vacancy.expires_at)))
        end
      end

      context "when the job has been scheduled" do
        let(:vacancy) { create(:vacancy, :future_publish) }
        let(:status) { "scheduled" }

        it "returns the correct text" do
          expect(subject).to eq(t("publishers.vacancies.show.heading_component.inset_text.scheduled", publish_date: format_date(vacancy.publish_on),
                                                                                                      expiry_time: format_time_to_datetime_at(vacancy.expires_at)))
        end
      end
    end
  end

  describe "#vacancy_complete_action_link" do
    subject { helper.vacancy_complete_action_link(vacancy, :working_patterns) }
    let(:link) { helper.govuk_button_link_to(t("publishers.vacancies.show.heading_component.action.complete"), organisation_job_build_path(vacancy.id, :working_patterns, back_to_show: "true"), class: "govuk-!-margin-bottom-0") }
    let(:vacancy) { create(:vacancy) }

    it "returns the correct link" do
      expect(subject).to eq(link)
    end
  end

  describe "#subject_options" do
    it "includes further education subjects" do
      expect(VACANCY_SEARCH_SUBJECT_OPTIONS).to include(["Animal care", ""])
    end

    it "does not include duplicate subject labels" do
      subject_names = VACANCY_SEARCH_SUBJECT_OPTIONS.map(&:first)

      expect(subject_names.map(&:downcase)).to eq(subject_names.map(&:downcase).uniq)
    end
  end

  describe "#organisation_type_options" do
    it "includes colleges" do
      expect(organisation_type_options).to include(["FE Colleges", nil])
    end
  end
end
