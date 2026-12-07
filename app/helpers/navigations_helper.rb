module NavigationsHelper
  def find_jobs_active?
    current_page?(root_path) || request.original_fullpath =~ %r{^/jobs[/?]}
  end

  def manage_jobs_active?
    current_page?(organisation_jobs_with_type_path) || request.original_fullpath =~ %r{^/organisation/jobs}
  end

  def messages_active?
    request.original_fullpath =~ %r{^/publishers/candidate_messages}
  end

  def statistics_active?
    request.original_fullpath =~ %r{^/publishers/current_year_statistics}
  end

  def notifications_active?
    request.original_fullpath =~ %r{^/publishers/notifications}
  end

  def profile_active?
    request.original_fullpath =~ %r{^/publishers/organisations}
  end

  def your_account_active?
    current_page?(jobseekers_account_path) || current_page?(publishers_account_path) || current_page?(publisher_root_path)
  end

  def account_breadcrumbs(current_page, parents = {})
    account_path = publisher_signed_in? ? publishers_account_path : jobseekers_account_path

    govuk_breadcrumbs breadcrumbs: { t("breadcrumbs.your_account") => account_path }.merge(parents, current_page => "")
  end
end
