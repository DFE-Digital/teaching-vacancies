raise "Aborting seeds - running in production with existing vacancies" if Rails.env.production? && Vacancy.any?

require "faker"
require "factory_bot_rails"

Gias::ImportSchoolsAndLocalAuthorities.call
Gias::ImportTrusts.new.call

ImportPolygonDataJob.perform_now
SetOrganisationSlugsJob.perform_later

bexleyheath_school = School.find_by!(urn: "137138")
weydon_trust = SchoolGroup.find_by!(uid: "16644")
southampton_la = SchoolGroup.find_by!(local_authority_code: "852")
#  Through school
abraham_moss = School.find_by!(urn: "150009")
#  sizth form or college
aston_maths = School.find_by!(urn: "151725")
# Catholic school
st_anthony = School.find_by!(urn: "151965")
# Church of England school
osmaston_cofe = School.find_by!(urn: "112847")

# academy special converter
oakwoods = School.find_by!(urn: "139468")
# community special school
northcott = School.find_by!(urn: "118138")
# Special free school
martinbacon = School.find_by!(urn: "147661")

# Roman Catholic College
loreto_college = School.find_by!(urn: "130503")

#  Agricultural college
oaklands_college = School.find_by!(urn: "130723")

# More active users - these are the only people who have vacancies made
active_users = [
  { email: "fisal.yusuf@education.gov.uk", family_name: "Yusuf", given_name: "Fisal" },
  { email: "kyle.macpherson@education.gov.uk", family_name: "MacPherson", given_name: "Kyle" },
  { email: "marc.sardon@education.gov.uk", family_name: "Sardon", given_name: "Marc" },
  { email: "richard.pattinson@education.gov.uk", family_name: "Pattinson", given_name: "Richard" },
  { email: "ronan.machugh@education.gov.uk", family_name: "Machugh", given_name: "Ronan" },
  { email: "stephen.dicks@education.gov.uk", family_name: "Dicks", given_name: "Stephen" },
]

# Less active team members - they have access, but don't get vacancies made by default
passive_users = [
  { email: "alisa.ali@education.gov.uk", family_name: "Ali", given_name: "Alisa" },
  { email: "david.thacker@education.gov.uk", family_name: "Thacker", given_name: "David" },
  { email: "jonathan.chambers@education.gov.uk", family_name: "Chambers", given_name: "Jonathan" },
  { email: "maureen.ekwugha@education.gov.uk", family_name: "Ekwugha", given_name: "Maureen" },
  { email: "michaela.chirgwin@education.gov.uk", family_name: "Chirgwin", given_name: "Michaela" },
  { email: "patrick.cootes@education.gov.uk", family_name: "Cootes", given_name: "Patrick" },
  { email: "vijay.kandhalu@education.gov.uk", family_name: "Kandhalu", given_name: "Vijay" },
  { email: "yuan.yuan@education.gov.uk", family_name: "Yuan", given_name: "Yuan" },
  { email: "yvonne.ridley@education.gov.uk", family_name: "Ridley", given_name: "Yvonne" },
]

users = active_users + passive_users

# Schools with phase 'n/a' are tricky to create dynamic vacancies for - they tend to be
# special schools that don't quite fit the primary/secondary/higher pattern
schools = [bexleyheath_school,
           aston_maths,
           weydon_trust.schools.detect { |s| s.phase != "not_applicable" && s.phase.exclude?("middle") },
           southampton_la.schools.detect { |s| s.phase == "nursery" },
           abraham_moss,
           st_anthony,
           oakwoods,
           northcott,
           martinbacon,
           loreto_college,
           oaklands_college,
           osmaston_cofe]

users.each.with_index do |user, index|
  organisations = [bexleyheath_school, weydon_trust, southampton_la, abraham_moss, aston_maths, st_anthony, osmaston_cofe, oaklands_college, loreto_college]
  publisher = Publisher.create!(oid: index.to_s, organisations: organisations, **user)

  organisations.each do |organisation|
    FactoryBot.create(:publisher_preference, publisher: publisher, organisation: organisation)
  end
  SupportUser.create(user)
  FactoryBot.create(:jobseeker, :for_seed_data, email: user[:email])
end

active_publishers = Publisher.where(email: active_users.map { |u| u.fetch(:email) })

schools.each do |school|
  phases = if school.phase.in?(%w[not_applicable middle_deemed_secondary])
             %w[secondary]
           elsif school.phase == "middle_deemed_primary"
             %w[primary]
           else
             [school.phase]
           end
  attrs = { organisations: [school],
            phases: phases,
            publisher_organisation: school,
            publisher: active_publishers.sample }
  10.times { FactoryBot.create(:vacancy, :for_seed_data, **attrs) }
  FactoryBot.create(:vacancy, :for_seed_data, :apply_via_website, **attrs)
  # Upload-form vacancies close sooner so they appear first in the default (closing date) sort
  2.times { FactoryBot.create(:vacancy, :for_seed_data, :with_uploaded_application_form, expiry_date: 3.months.from_now, **attrs) }
  FactoryBot.create(:vacancy, :for_seed_data, :future_publish, **attrs)
  FactoryBot.create(:draft_vacancy, :for_seed_data, **attrs)
  FactoryBot.build(:vacancy, :for_seed_data, :expired, **attrs).save(validate: false)
end

# avoid users turning up in waaay to many orgs in review apps
dummy_publisher = FactoryBot.create(:publisher)

School.schools_visible_to_jobseekers.find_in_batches(batch_size: 4).map(&:last).each do |school|
  phases = if school.phase.in?(%w[not_applicable middle_deemed_secondary])
             %w[secondary]
           elsif school.phase == "middle_deemed_primary"
             %w[primary]
           else
             [school.phase]
           end
  attrs = { organisations: [school],
            phases: phases,
            publisher_organisation: school,
            publisher: dummy_publisher }
  FactoryBot.create(:vacancy, :for_seed_data, **attrs)
end

# Vacancies at Weydon trust central office
attrs = { organisations: [weydon_trust], phases: %w[secondary], publisher_organisation: weydon_trust, publisher: active_publishers.sample }
FactoryBot.create(:vacancy, :for_seed_data, **attrs)

# Vacancies at multiple schools in Weydon trust
attrs = { organisations: weydon_trust.schools, phases: %w[secondary], publisher_organisation: weydon_trust, publisher: active_publishers.sample }
# need some secondary jobs with subjects sometimes
10.times { FactoryBot.create(:vacancy, :for_seed_data, **attrs) }

# Vacancies at multiple schools in Southampton local authority
attrs = { organisations: southampton_la.schools.first(5), phases: %w[primary], publisher_organisation: southampton_la, publisher: active_publishers.sample }
FactoryBot.create(:vacancy, :for_seed_data, **attrs)

# Jobseekers
FactoryBot.create(:jobseeker, email: "jobseeker@contoso.com")
50.times { |i| FactoryBot.create(:jobseeker, email: "jobseeker#{i}@contoso.com") }

emails_with_fewer_applications = ["jobseeker@contoso.com"] + active_publishers.map(&:email)
# Job Applications
statuses = JobApplication.statuses.keys
PublishedVacancy.kept.listed.where(enable_job_applications: true).first(50).each do |vacancy|
  Jobseeker.where.not(email: emails_with_fewer_applications).each do |jobseeker|
    application_status = JobApplication.statuses.keys.sample
    FactoryBot.create(:job_application, :for_seed_data, :"status_#{application_status}",
                      referees: FactoryBot.build_list(:referee, 2, email: emails_with_fewer_applications.sample),
                      jobseeker: jobseeker, vacancy: vacancy)
  end

  # only add 1 fake job application per-status to DFE jobseekers
  random_status = statuses.delete(statuses.sample)
  # Ensures each one of the statuses gets used.
  next unless random_status

  Jobseeker.where(email: emails_with_fewer_applications).each do |jobseeker|
    FactoryBot.create(:job_application, :for_seed_data, :"status_#{random_status}", jobseeker: jobseeker, vacancy: vacancy)
  end
end

## Jobseeker Profiles
location_preference_names = schools.map(&:postcode)

Jobseeker.find_each do |jobseeker|
  Jobseeker.transaction do
    FactoryBot.create(:jobseeker_profile, :for_seed_data, :with_personal_details,
                      qualifications: FactoryBot.build_list(:qualification, 1, :for_seed_data, job_application: nil),
                      employments: FactoryBot.build_list(:profile_employment, 1, :for_seed_data),
                      jobseeker: jobseeker) do |jobseeker_profile|
      FactoryBot.create(:job_preferences, :for_seed_data, jobseeker_profile: jobseeker_profile) do |job_preferences|
        FactoryBot.create(:job_preferences_location, job_preferences:, name: location_preference_names.sample)
      end
    end
    FactoryBot.create(:daily_subscription, :with_some_criteria, email: jobseeker.email)
  end
end

# still need to delete jobs without an organisation
Vacancy.includes(:organisations).find_each.reject { |v| v.organisation.present? }.each(&:destroy)

# ATS API client and its vacancies, for testing locally or on review apps.
# Most live vacancies come in through the ATS API, so review apps need some too.
ats_api_client = PublisherAtsApiClient.create!(
  name: "Testing ATS Client",
  api_key: ENV.fetch("ATS_API_CLIENT_TESTING_API_KEY") { SecureRandom.hex(20) },
  last_rotated_at: Time.current,
)

ats_job_titles = [
  "Teacher of English",
  "Teacher of Maths",
  "Teacher of Science",
  "Class Teacher",
  "Head of Geography",
  "Teaching Assistant",
  "SENCo",
  "Deputy Headteacher",
  "School Business Manager",
  "Site Manager",
].freeze

weydon_schools = weydon_trust.schools.first(3)
ats_organisations = schools.map { |school| { organisations: [school], phase: school.phase } }
ats_organisations << { organisations: weydon_schools, phase: weydon_schools.first.phase }
ats_organisations << { organisations: [weydon_trust], phase: weydon_schools.first.phase }

30.times do |index|
  organisation = ats_organisations[index % ats_organisations.size]
  # Spread closing dates either side of the 6 months used by the other seeded vacancies, so external vacancies
  # appear on the first page of the default (closing date) search results.
  expires_at = (index + 1).weeks.from_now.change(hour: 12)

  FactoryBot.create(
    :external_vacancy,
    :for_seed_data,
    salary_type: :salary,
    publisher: nil,
    publisher_organisation: nil,
    publisher_ats_api_client: ats_api_client,
    external_source: nil,
    external_advert_url: "https://ats.example.com/jobs/SEED-#{index + 1}",
    external_reference: "SEED-#{index + 1}",
    expires_at: expires_at,
    job_title: ats_job_titles[index % ats_job_titles.size],
    phases: [Vacancy::PHASES.key?(organisation[:phase].to_sym) ? organisation[:phase] : "secondary"],
    organisations: organisation[:organisations],
  )
end
# AdminUser.create!(email: "admin@example.com", password: "password", password_confirmation: "password") if Rails.env.development?
