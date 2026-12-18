require "rails_helper"

RSpec.describe "vacancies/campaign_landing_page" do
  include Pagy::Backend

  subject(:campaign_landing_view) { Capybara.string(rendered) }

  let(:school) { build_stubbed(:school, geopoint: "POINT(-0.019501 51.504949)") }
  let(:school2) { build_stubbed(:school, geopoint: "POINT(-1.8964 52.4820)") }

  let(:recent_part_time_maths_job) do
    build_stubbed(
      :vacancy,
      :secondary,
      :past_publish,
      :apply_via_website,
      job_roles: %w[teacher],
      working_patterns: %w[part_time],
      publish_on: Date.current - 1,
      job_title: "Maths Teacher",
      subjects: %w[Mathematics],
      organisations: [school],
      expires_at: Date.current + 1,
    )
  end

  let(:older_part_time_maths_job) do
    build_stubbed(
      :vacancy,
      :past_publish,
      :secondary,
      :apply_via_website,
      job_roles: %w[teacher],
      working_patterns: %w[part_time],
      publish_on: Date.current - 2,
      job_title: "Maths Teacher",
      subjects: %w[Mathematics],
      organisations: [school2],
      expires_at: Date.current + 3,
    )
  end
  let(:vacancies) { [recent_part_time_maths_job, older_part_time_maths_job].map(&:decorate) }
  let(:campaign_page) { CampaignPage["FAKE1+CAMPAIGN"] }
  let(:campaign_params) { CampaignSearchParamsMerger.new({ email_parttime: "true" }, campaign_page).merged_params }
  let(:vacancies_search) { Search::VacancySearch.new(form.to_hash) }
  let(:pagy) { pagy_array(vacancies).first }
  let(:search_results) { campaign_landing_view.find_by_id("search-results") }

  before do
    allow(vacancies_search).to receive(:vacancies) { vacancies }
    assign :campaign_page, campaign_page
    assign :form, form
    assign :jobseeker_name, "John"
    assign :subject, "Mathematics"
    assign :vacancies_search, vacancies_search
    assign :vacancies, vacancies
    assign :pagy, pagy

    render
  end

  context "with a location" do
    let(:form) { Jobseekers::SearchForm.new(campaign_params.merge(landing_page: campaign_page, location: "London")) }

    it "sorts by distance" do
      expect(campaign_landing_view).to have_select("Sort by", selected: "Distance")
    end
  end

  context "without a location" do
    let(:form) { Jobseekers::SearchForm.new(campaign_params.merge(landing_page: campaign_page)) }

    context "with no results" do
      let(:vacancies) { [] }

      it "has no results" do
        expect(campaign_landing_view).to have_css("h1", text: "John, find the right mathematics fake job for you")
      end
    end

    it "contains the expected content and vacancies with personalized jobseeker name" do
      expect(campaign_landing_view).to have_css("h1", text: "John, find the right mathematics fake job for you")

      expect(campaign_landing_view).to have_css("#search-results")
      expect(search_results).to have_link(recent_part_time_maths_job.job_title, href: job_path(recent_part_time_maths_job))
      expect(search_results).to have_link(older_part_time_maths_job.job_title, href: job_path(older_part_time_maths_job))
      expect(campaign_landing_view).to have_css(".sort-container")
      expect(campaign_landing_view).to have_select("Sort by", selected: "Ending soon")
    end
  end
end
