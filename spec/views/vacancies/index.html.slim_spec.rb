require "rails_helper"

RSpec.describe "vacancies/index" do
  include Pagy::Backend

  subject(:index_view) { Capybara.string(rendered) }

  let(:form) { Jobseekers::SearchForm.new(search_criteria) }
  let(:vacancies_search) { Search::VacancySearch.new(form.to_hash, sort:) }
  let(:school) { create(:school, :with_image) }
  let(:vacancy) { create(:vacancy, :secondary, job_title: "Head of Hogwarts", subjects: %w[Potions], working_patterns: %w[part_time], organisations: [school]) }
  let(:vacancies) { [vacancy].map(&:decorate) }
  let(:sort) { form.sort }
  let(:pagy) { pagy_array(build_stubbed_list(:vacancy, 2)).first }

  before do
    allow(sort).to receive(:many?).and_return(false)
    allow(vacancies_search).to receive(:vacancies) { vacancies }
    assign :form, form
    assign :vacancies_search, vacancies_search
    assign :landing_page, landing_page
    assign :vacancies, vacancies
    assign :pagy, pagy

    render
  end

  context "with a landing page" do
    let(:landing_page) { LandingPage["part-time-potions-and-sorcery-teacher-jobs"] }
    let(:search_criteria) { {} }

    describe "landing pages" do
      it "contains the expected content and vacancies" do
        expect(rendered).to have_css("h1", text: "Jobs (1)")
        expect(rendered).to have_link("Head of Hogwarts")
        expect(rendered).to have_link(vacancy.job_title.to_s)
        expect(rendered).to have_css("p", text: school.name)
      end
    end
  end

  context "without a landing page" do
    let(:landing_page) { nil }
    let(:summary) { "details.search-summary[data-controller='search-summary']" }
    let(:filters_toggle) { ".search-toolbar .panel-component.js-action a.panel-component__toggle" }

    context "with a keyword and a filter" do
      let(:search_criteria) { { keyword: "Hogwarts", working_patterns: %w[part_time] } }

      it "summarises the search and lets the user change it" do
        expect(index_view).to have_css("#{summary}[open][data-search-summary-collapsible-value='true'] summary", text: "Hogwarts")
        expect(index_view).to have_css("#{summary} summary", text: I18n.t("jobs.search_summary.change"))
        expect(index_view).to have_css("#{summary} #keyword-field")
      end

      it "shows the number of filters on the filters button and no filter tags outside the panel" do
        expect(index_view).to have_css(filters_toggle, text: I18n.t("jobs.search.filters_toggle", count: 1))
        expect(index_view).to have_no_css(".panel-component .filters-list")
      end

      it "shows the job alert link under the heading for desktop and after the results for mobile" do
        expect(index_view).to have_css("p.search-results__desktop-only", text: I18n.t("subscriptions.link.text"))
        expect(index_view).to have_css("#search-results p.search-results__mobile-only", text: I18n.t("subscriptions.link.text"))
      end
    end

    context "with no keyword, location or filters" do
      let(:search_criteria) { {} }

      it "keeps the search open" do
        expect(index_view).to have_css("#{summary}[open][data-search-summary-collapsible-value='false'] summary", text: I18n.t("jobs.search_summary.empty"))
      end

      it "shows the filters button without a count" do
        expect(index_view).to have_css(filters_toggle, exact_text: I18n.t("jobs.search.filters_toggle", count: 0))
      end

      it "does not show the job alert link" do
        expect(index_view).to have_no_link(I18n.t("subscriptions.link.text"))
      end
    end
  end

  context "with a multi-keyword location landing page" do
    let(:search_criteria) { landing_page.criteria }
    let(:landing_page) { KeywordLocationLandingPage.new("early-years-teacher", "coventry") }

    it "converts the keywords back to their original" do
      expect(index_view.find_by_id("keyword-field")["value"]).to eq("early years teacher")
    end

    it "converts the location back to its original" do
      expect(rendered).to have_content("Coventry")
    end
  end
end
