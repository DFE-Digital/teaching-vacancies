require "rails_helper"

RSpec.describe "publishers/your_accounts/show" do
  let(:organisation) { build_stubbed(:school) }
  let(:unread_notifications_count) { 0 }

  before do
    without_partial_double_verification do
      allow(view).to receive(:current_organisation).and_return(organisation)
    end
    assign(:unread_notifications_count, unread_notifications_count)
    render
  end

  it "shows the organisation name and page title" do
    expect(rendered).to have_css("span.govuk-caption-l", text: organisation.name)
    expect(rendered).to have_css("h1", text: I18n.t("publishers.your_accounts.show.page_title"))
  end

  it "links to create a job listing and a job template" do
    expect(rendered).to have_link(I18n.t("buttons.create_job"), href: organisation_jobs_start_path)
    expect(rendered).to have_link(I18n.t("buttons.create_template"), href: new_organisation_vacancy_template_path)
  end

  it "links to each account section" do
    expect(rendered).to have_link(I18n.t("publishers.your_accounts.show.manage_jobs.link"), href: organisation_jobs_with_type_path)
    expect(rendered).to have_link(I18n.t("publishers.your_accounts.show.messages.link"), href: publishers_candidate_messages_path)
    expect(rendered).to have_link(I18n.t("publishers.your_accounts.show.statistics.link"), href: publishers_current_year_statistics_path)
    expect(rendered).to have_link(I18n.t("publishers.your_accounts.show.notifications.link_with_count_html", count: 0), href: publishers_notifications_path, exact_text: true)
    expect(rendered).to have_link(I18n.t("publishers.your_accounts.show.profile.link"), href: publishers_organisation_path(organisation))
  end

  context "with unread notifications" do
    let(:unread_notifications_count) { 3 }

    it "shows the unread count next to the notifications link" do
      link_text = strip_tags(I18n.t("publishers.your_accounts.show.notifications.link_with_count_html", count: unread_notifications_count))
      expect(rendered).to have_link(link_text, href: publishers_notifications_path, exact_text: true)
    end
  end

  it "shows an icon for each section" do
    %w[manage-jobs messages statistics notifications profile].each do |icon|
      expect(rendered).to have_css("span.icon.account-section__icon--publisher-#{icon}")
    end
  end
end
