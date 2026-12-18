require "digest"

# rubocop:disable Metrics/ClassLength
class Organisation < ApplicationRecord
  before_save :update_searchable_content

  include PgSearch::Model
  extend FriendlyId

  include Discard::Model

  has_rich_text :description

  SPECIAL_SCHOOL_TYPES = ["Community special school", "Foundation special school", "Non-maintained special school", "Academy special converter", "Academy special sponsor led", "Free schools special"].freeze
  NON_FAITH_RELIGIOUS_CHARACTER_TYPES = ["None", "Does not apply"].freeze
  OUT_OF_SCOPE_DETAILED_SCHOOL_TYPES = [
    "Other independent school",
    "Online provider",
    "British schools overseas",
    "Institution funded by other government department",
    "Miscellaneous",
    "Offshore schools",
    "Service children’s education",
    "Special post 16 institution",
    "Other independent special school",
    "Higher education institutions",
    "Welsh establishment",
  ].freeze

  CLOSED_ESTABLISHMENT_STATUSES = %w[Closed].freeze
  OPEN_ESTABLISHMENT_STATUSES = ["Open", "Open, but proposed to close", "Proposed to open"].freeze
  COLLEGE_SCHOOL_TYPE = "Colleges".freeze
  FE_DETAILED_SCHOOL_TYPE = "Further education".freeze

  friendly_id :slug_candidates, use: %i[slugged history]

  has_one_attached :logo, service: :azure_storage_images_and_logos
  has_one_attached :photo, service: :azure_storage_images_and_logos

  has_many :organisation_vacancies, dependent: :restrict_with_error
  has_many :vacancies, through: :organisation_vacancies
  has_many :publisher_vacancies, class_name: "Vacancy", foreign_key: :publisher_organisation_id, dependent: :destroy

  has_many :organisation_publishers, dependent: :destroy
  has_many :publishers, through: :organisation_publishers
  has_many :publisher_preferences, dependent: :destroy
  has_many :organisation_publisher_preferences, dependent: :destroy

  has_many :vacancy_templates, dependent: :destroy

  scope :not_closed, -> { where.not(establishment_status: CLOSED_ESTABLISHMENT_STATUSES) }
  scope :schools, -> { where(type: "School") }
  scope :school_groups, -> { where(type: "SchoolGroup") }
  scope :trusts, -> { school_groups.where.not(uid: nil) }
  scope :trusts_not_closed, -> { trusts.where.not("gias_data ->> 'Group Status' IN (?)", CLOSED_ESTABLISHMENT_STATUSES) }
  scope :local_authorities, -> { school_groups.where.not(local_authority_code: nil) }
  scope :in_vacancy_ids, ->(ids) { joins(:organisation_vacancies).where(organisation_vacancies: { vacancy_id: ids }).distinct }

  scope :search_by_location, lambda { |location_query, radius_in_miles, polygon: nil, sort_by_distance: false|
    OrganisationLocationQuery.new(current_scope).call(location_query, radius_in_miles, polygon: polygon, sort_by_distance: sort_by_distance)
  }

  pg_search_scope :search_by_name,
                  against: :name,
                  using: { tsearch: { prefix: true, tsvector_column: "searchable_content" } }

  scope :not_out_of_scope, -> { where.not(detailed_school_type: OUT_OF_SCOPE_DETAILED_SCHOOL_TYPES).or(where(detailed_school_type: nil)) }

  scope :schools_visible_to_jobseekers, -> { schools.kept.not_closed.not_out_of_scope }
  scope :visible_to_jobseekers, -> { schools_visible_to_jobseekers.or(Organisation.kept.trusts_not_closed) }

  scope :colleges, -> { where(school_type: COLLEGE_SCHOOL_TYPE, detailed_school_type: FE_DETAILED_SCHOOL_TYPE) }
  scope :not_fe_colleges, -> { where.not(id: colleges) }
  # discarded/closed organisations cant publish vacancies.
  scope :eligible_for_external_publishing, -> { kept }

  scope :without_publishers_accepted_terms, lambda {
    where.not(id: OrganisationPublisher.joins(:publisher).where.not(publishers: { accepted_terms_at: nil }).select(:organisation_id))
  }

  scope :in_scope_schools, -> { schools.kept.not_out_of_scope.where.not(school_type: COLLEGE_SCHOOL_TYPE).or(Organisation.trusts) }

  scope :faith_schools, -> { where.not(religious_character: NON_FAITH_RELIGIOUS_CHARACTER_TYPES) }

  # This can safely ignore the 'extra' LA mappings as it is always called with a scope which excludes LAs in the first place
  scope :with_live_vacancies, lambda {
    # use inner/right join to just select organisations with live vacancies
    organisations = joins(:vacancies).merge(PublishedVacancy.live)

    groups, schools = organisations.partition(&:school_group?)

    all_organisations = groups + schools.map { |school| [school] + school.school_groups }.flatten
    where(id: all_organisations.map(&:id))
  }

  validates :email, email_address: true, if: -> { email_changed? } # Allows data created prior to validation to still be valid

  alias_attribute :data, :gias_data

  enum :phase, {
    not_applicable: 0,
    nursery: 1,
    primary: 2,
    middle_deemed_primary: 3,
    secondary: 4,
    middle_deemed_secondary: 5,
    sixth_form_or_college: 6,
    through: 7,
  }

  self.ignored_columns += %i[locality address3]

  # for ActiveAdmin
  class << self
    # simplecov:disable
    def ransackable_associations(_auth_object = nil)
      %w[logo_attachment
         logo_blob
         organisation_publisher_preferences
         organisation_publishers
         organisation_vacancies
         photo_attachment
         photo_blob
         publisher_preferences
         publisher_vacancies
         publishers
         rich_text_description
         slugs
         vacancies
         vacancy_templates]
    end

    def ransackable_attributes(_auth_object = nil) # rubocop:disable Metrics/MethodLength
      %w[address
         county
         description
         detailed_school_type
         email
         establishment_status
         group_type
         local_authority_code
         local_authority_within
         maximum_age
         minimum_age
         name
         phase
         postcode
         region
         religious_character
         school_type
         town
         uid
         urn]
    end
    # simplecov:enable
  end

  def live_group_vacancies
    Vacancy.none
  end

  def all_internal_vacancies
    Vacancy.in_organisation_ids(all_organisation_ids).internal
  end

  def all_listed_internal_vacancies
    PublishedVacancy.internal.in_organisation_ids(all_organisation_ids).listed
  end

  def all_live_vacancies
    PublishedVacancy.in_organisation_ids(all_organisation_ids).live
  end

  def name
    local_authority? ? "#{read_attribute(:name)} local authority" : read_attribute(:name)
  end

  def url
    url_override.presence || super
  end

  def schools_outside_local_authority
    local_authorities_extra_schools = Rails.configuration.local_authorities_extra_schools.to_h.transform_keys(&:to_s)

    if local_authority_code && local_authorities_extra_schools
      school_urns = local_authorities_extra_schools[local_authority_code]
      School.kept.where(urn: school_urns)
    else
      School.none
    end
  end

  def school?
    is_a?(School)
  end

  def school_group?
    is_a?(SchoolGroup)
  end

  def trust?
    uid.present?
  end

  def local_authority?
    local_authority_code.present?
  end

  def trust_or_la?
    trust? || local_authority?
  end

  def refresh_gias_data_hash
    computed_hash = gias_data.presence && Digest::SHA256.hexdigest(gias_data.to_s)
    return if gias_data_hash == computed_hash

    update(gias_data_hash: computed_hash)
  end

  def has_ofsted_report?
    urn.present?
  end

  def profile_complete?
    %i[email safeguarding_information logo photo url].all? { |attr| send(attr).present? } && description.body.present?
  end

  def self.update_all_searchable_content!
    Organisation.all.find_each do |organisation|
      organisation.update_columns(searchable_content: organisation.generate_searchable_content)
    end
  end

  def update_searchable_content
    self.searchable_content = generate_searchable_content
  end

  def generate_searchable_content
    Search::Postgres::TsvectorGenerator.new(
      a: [name],
    ).tsvector
  end

  # Friendly_id method to control whether new friendly IDs are created when a model is updated
  def should_generate_new_friendly_id?
    name_changed? || super
  end

  # Interface called by ActiveStorage::Blob (MalwareScannable) when one of this
  # record's attached blobs is found unsafe. Purges the offending photo/logo and
  # notifies publishers. Each model that owns scannable attachments defines its own.
  def handle_unsafe_attachment(attachment)
    attachment.purge_later
    malware_scan_notifier_for(attachment.name)&.with(organisation: self)&.deliver
  end

  private

  def slug_candidates
    [:name, %i[name town], %i[name postcode]]
  end

  def malware_scan_notifier_for(name)
    case name
    when "photo" then Publishers::OrganisationPhotoMalwareScanNotifier
    when "logo"  then Publishers::OrganisationLogoMalwareScanNotifier
    end
  end
end
# rubocop:enable Metrics/ClassLength
