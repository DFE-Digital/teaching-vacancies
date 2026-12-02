module VacanciesHelper
  include VacanciesOptionsHelper
  include AddressHelper
  include LinksHelper

  WORD_EXCEPTIONS = %w[and the of upon].freeze

  SEARCH_SUMMARY_SEPARATOR = " · ".freeze

  TAG_COLOURS = {
    published: "green",
    draft: "grey",
    closed: "red",
    scheduled: "yellow",
  }.with_indifferent_access

  def tag_name(vacancy)
    if vacancy.draft?
      :draft
    elsif vacancy.pending?
      :scheduled
    elsif vacancy.expired?
      :closed
    else
      # vacancy.live?
      :published
    end
  end

  def fe_college_teaching_job_roles_options
    [["teacher", I18n.t("helpers.label.publishers_job_listing_job_role_form.teaching_job_role_options.teacher")]]
  end

  def teaching_job_roles_options
    Vacancy::TEACHING_JOB_ROLES.map { |option| [option, I18n.t("helpers.label.publishers_job_listing_job_role_form.teaching_job_role_options.#{option}")] }
  end

  def support_job_roles_options
    Vacancy::SUPPORT_JOB_ROLES.map { |option| [option, I18n.t("helpers.label.publishers_job_listing_job_role_form.support_job_role_options.#{option}")] }
  end

  def school_support_job_roles_options
    Vacancy::SCHOOL_SUPPORT_JOB_ROLES.map { |option| [option, I18n.t("helpers.label.publishers_job_listing_job_role_form.support_job_role_options.#{option}")] }
  end

  def vacancy_tag(state)
    govuk_tag(text: t("publishers.vacancies.show.heading_component.status_tag.#{state}"), html_attributes: { class: "vertical-align-middle govuk-!-margin-left-1" }, colour: TAG_COLOURS.fetch(state))
  end

  def humanize_array(items)
    items.reject(&:blank?).map(&:humanize).join(", ")
  end

  # Job adverts accept two formats (documented in the ATS API schema): HTML markup
  # restricted to the tags allowed by `config.action_view.sanitized_allowed_tags`,
  # or plain text where newlines map to br/p tags.
  def formatted_job_advert(job_advert)
    if job_advert&.match?(%r{</?(#{Regexp.union(ActionView::Base.sanitized_allowed_tags.to_a)})[\s/>]}i)
      # The ApplicationHelper#sanitize override returns a plain String, so re-mark the sanitised output as safe.
      sanitize(job_advert).html_safe
    else
      simple_format(job_advert)
    end
  end

  def vacancy_form_type(vacancy)
    return t("publishers.vacancies.application_form_type.uploaded_document") if vacancy.uploaded_form?

    if vacancy.enable_job_applications
      if vacancy.catholic?
        t("publishers.vacancies.application_form_type.catholic")
      elsif vacancy.other_religion?
        t("publishers.vacancies.application_form_type.other_religion")
      else
        t("publishers.vacancies.application_form_type.no_religion")
      end
    else
      t("publishers.vacancies.application_form_type.other")
    end
  end

  def page_title_prefix(step_process, form_object)
    page_heading = t("publishers.vacancies.steps.#{step_process.current_step}")
    create_or_edit = step_process.vacancy.published? ? "edit" : "create"
    section_number = step_process.current_step_group_number

    prefix = if form_object.errors.present?
               "Error: "
             else
               ""
             end

    "#{prefix}#{page_heading} - #{t("publishers.vacancies.build.page_title.#{create_or_edit}", section_number: section_number)}"
  end

  def review_page_title_prefix(vacancy)
    heading = t("publishers.vacancies.review.heading", status: (vacancy.publish_on&.future? ? "schedule" : "publish"))
    t("publishers.vacancies.review.page_title", heading: heading)
  end

  def publishers_show_page_title_prefix(vacancy)
    t("publishers.vacancies.show.page_title", job_title: vacancy.job_title)
  end

  def organisation_type_value(vacancy)
    organisation_type(vacancy.organisation)
  end

  def vacancy_job_location_summary(vacancy)
    return vacancy.organisation_name if vacancy.organisation.is_a?(School)

    if vacancy.organisations.many?
      t("organisations.job_location_summary.at_multiple_locations_with_count", count: vacancy.organisations.count)
    else
      t("organisations.job_location_summary.central_office")
    end
  end

  def vacancy_job_locations(vacancy)
    safe_join(
      vacancy.organisations.map do |organisation|
        tag.li("#{organisation.school? ? organisation.name : t('organisations.job_location_heading.central_office')}, #{full_address(organisation)}")
      end,
    )
  end

  def vacancy_job_location(vacancy)
    organisation = vacancy.organisation
    return "#{t('organisations.job_location_summary.at_multiple_locations')}, #{organisation.name}" if vacancy.organisations.many?

    if vacancy.for_an_fe_college? && vacancy.job_address_fields.reject(&:blank?).any?
      address_join([organisation.name, vacancy.job_address_town, vacancy.job_address_county])
    else
      address_join([organisation.name, organisation.town, organisation.county])
    end
  end

  def local_authority_job_location_hint(current_publisher_preference)
    t("helpers.hint.publishers_job_listing_schools_form.edit_schools_html",
      link: govuk_link_to(t("helpers.hint.publishers_job_listing_schools_form.add_school"),
                          edit_publishers_publisher_preference_path(current_publisher_preference),
                          class: "govuk-link--no-visited-state"))
  end

  def vacancy_full_job_location(vacancy)
    organisation = vacancy.organisation
    text = address_join([organisation.name, organisation.town, organisation.county, organisation.postcode])
    if vacancy.organisations.many?
      t("organisations.full_job_location", name: text, count: vacancy.organisations.size - 1)
    elsif vacancy.for_an_fe_college?
      address_join([organisation.name, vacancy_address(vacancy)])
    else
      text
    end
  end

  def vacancy_address(vacancy)
    job_specific_address = vacancy.job_address_fields.reject(&:blank?)
    return job_specific_address.join(", ") if job_specific_address.any?

    [vacancy.organisation.address, vacancy.organisation.town, vacancy.organisation.county, vacancy.organisation.postcode].reject(&:blank?).join(", ")
  end

  def vacancy_listing_page_title_prefix(vacancy)
    "#{vacancy.job_title} - #{vacancy.organisation_name}"
  end

  # Determines a set of breadcrumbs for a vacancy view page based on whether the user has arrived
  # there from a search results page (take them back to search results) or somewhere else (take
  # them to the appropriate landing page, or if all else fails, the "all jobs" page)
  def vacancy_breadcrumbs(vacancy) # rubocop:disable Metrics/AbcSize
    referrer = request_referrer
    referred_from_jobs_path = referrer.host == request.host && referrer.path == jobs_path

    parent_breadcrumb = if (organisation_slug = referrer_organisation_slug(referrer))
                          landing_page = OrganisationLandingPage[organisation_slug]
                          { landing_page.name => organisation_landing_page_path(organisation_slug) }
                        elsif referred_from_jobs_path
                          { t("breadcrumbs.jobs") => request.referrer }
                        elsif (lp = LandingPage.matching(job_roles: [vacancy.job_roles.first]))
                          { lp.title => landing_page_path(lp.slug) }
                        else
                          { t("breadcrumbs.jobs") => jobs_path }
                        end

    {
      "#{t('breadcrumbs.home')}": root_path,
      **parent_breadcrumb,
    }
  end

  def organisation_landing_page_breadcrumbs(organisation_slug)
    landing_page = OrganisationLandingPage[organisation_slug]
    {
      t("breadcrumbs.home") => root_path,
      landing_page.name => nil,
    }
  end

  def vacancy_activity_log_item(attribute, new_value, organisation_type) # rubocop:disable Metrics/AbcSize
    new_value.map! { |value| Vacancy.array_enums[attribute.to_sym].key(value).humanize } if attribute.to_sym.in?(Vacancy.array_enums)

    case attribute
    when "job_roles", "key_stages", "subjects", "working_patterns"
      t("publishers.activity_log.#{attribute}", new_value: new_value.to_sentence, count: new_value.count)
    when "expires_at", "starts_on", "earliest_start_date", "latest_start_date"
      new_value.nil? ? t("publishers.activity_log.#{attribute}.deleted") : t("publishers.activity_log.#{attribute}.changed", new_value: format_date(new_value.to_date))
    when "other_start_date_details"
      new_value.nil? ? t("publishers.activity_log.#{attribute}.deleted") : t("publishers.activity_log.#{attribute}.changed", new_value: new_value)
    when "school_visits"
      t("publishers.activity_log.school_visits", organisation_type: organisation_type.capitalize, new_value: new_value)
    else
      t("publishers.activity_log.#{attribute}", new_value: new_value.humanize)
    end
  end

  def vacancy_working_patterns_summary(vacancy)
    working_patterns = vacancy.working_patterns.map do |working_pattern|
      Vacancy.human_attribute_name("working_patterns.#{working_pattern}").downcase
    end

    working_patterns << "open to job share" if vacancy.is_job_share

    working_patterns.join(", ").capitalize
  end

  def vacancy_working_patterns(vacancy)
    tag.li do
      if vacancy.working_patterns_details.present?
        "#{vacancy_working_patterns_summary(vacancy)}: #{vacancy.working_patterns_details}"
      else
        vacancy_working_patterns_summary(vacancy)
      end
    end
  end

  def vacancy_how_to_apply_step(vacancy)
    case vacancy.receive_applications
    when "email"
      :application_form
    when "website"
      :application_link
    else
      :how_to_receive_applications
    end
  end

  # only used in publisher dashboard for classification into buckets
  def vacancy_publication_status(vacancy)
    if vacancy.expired?
      :expired
    elsif vacancy.pending?
      :pending
    elsif vacancy.published?
      :live
    else
      :draft
    end
  end

  def search_summary_text(vacancies_search)
    parts = [vacancies_search.keyword.presence]
    if vacancies_search.organisation_slug.blank? && vacancies_search.location.present?
      parts << vacancies_search.location
      radius = vacancies_search.radius.to_i
      parts << t("jobs.search_summary.within_miles", count: radius) if radius.positive?
    end
    parts.compact.join(SEARCH_SUMMARY_SEPARATOR).presence
  end

  def organisation_type_options
    [
      [I18n.t("helpers.label.publishers_job_listing_contract_information_form.organisation_type_options.academy"), "includes free schools"],
      [I18n.t("helpers.label.publishers_job_listing_contract_information_form.organisation_type_options.local_authority"), nil],
      [I18n.t("helpers.label.publishers_job_listing_contract_information_form.organisation_type_options.colleges"), nil],
    ]
  end

  def ect_status_options
    %w[ect_suitable qts_not_needed].map { |ect_type| [ect_type, I18n.t("jobs.filters.#{ect_type}")] }
  end

  def phase_options
    Vacancy.phases.keys.map do |option|
      [option, I18n.t("helpers.label.publishers_job_listing_education_phases_form.phases_options.#{option}")]
    end
  end

  WORKING_PATTERN_FILTER_OPTIONS = %w[full_time part_time job_share].freeze

  def working_pattern_options
    WORKING_PATTERN_FILTER_OPTIONS.map do |option|
      [option, I18n.t("helpers.label.publishers_job_listing_contract_information_form.working_patterns_options.#{option}")]
    end
  end

  def visa_sponsorship_availability_options
    [["true", I18n.t("jobs.filters.visa_sponsorship_availability.option")]]
  end

  def visa_sponsorship_availability_options_for_subscription
    [["true", I18n.t("jobs.filters.visa_sponsorship_availability.subscriptions")]]
  end

  QuickApplyOptions = Data.define(:hint, :first, :last)
  private_constant :QuickApplyOptions

  def quick_apply_options
    [
      QuickApplyOptions.new(
        first: "quick_apply",
        last: I18n.t("helpers.label.publishers_job_listing_applying_for_the_job_form.quick_apply"),
        hint: I18n.t("helpers.label.publishers_job_listing_applying_for_the_job_form.quick_apply_hint"),
      ),
    ]
  end

  def school_type_options
    %w[faith_school special_school].map do |school_type|
      [school_type, I18n.t("organisations.filters.#{school_type}")]
    end
  end

  private

  def request_referrer
    URI(request.referrer.presence || "")
  rescue URI::InvalidURIError
    URI("")
  end

  def referrer_organisation_slug(referrer)
    organisation_slug = referrer.path.gsub("/organisations/", "")

    return unless referrer.host == request.host && OrganisationLandingPage.exists?(organisation_slug)

    organisation_slug
  end

  # Google Charts claims to have a 'textStyle' option for the whole chart,
  # but it doesn't appear to work hence these work-arounds
  def donut_chart_options
    text_style = {
      color: "#000000",
      fontSize: 16,
      fontName: "GDS Transport",
    }

    {
      library: {
        tooltip: { textStyle: text_style },
        legend: { textStyle: text_style },
      },
    }
  end

  def bar_chart_options
    text_style = {
      color: "#000000",
      fontSize: 18,
      fontName: "GDS Transport",
    }

    gov_uk_blue = "#1d70b8"

    {
      library: {
        hAxis: { textStyle: text_style },
        tooltip: { textStyle: text_style },
        vAxis: { textStyle: text_style },
      },
      colors: [gov_uk_blue],
    }
  end
end
