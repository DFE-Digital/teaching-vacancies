# rubocop:disable Metrics/ClassLength
class JobApplication < ApplicationRecord
  before_save :update_status_timestamp, if: %i[will_save_change_to_status? ignore_manually_set_timestamps?]
  before_save :update_online_checks_timestamp, if: :will_save_change_to_online_checks?
  before_save :reset_support_needed_details
  before_save :reset_previous_names
  after_save :anonymise_equal_opportunities_fields, if: -> { saved_change_to_status? && status == "submitted" }
  after_save :update_conversation_searchable_content, if: lambda {
    conversations.present? && (saved_change_to_first_name? || saved_change_to_last_name?)
  }

  extend ArrayEnum

  array_enum completed_steps: {
    personal_details: 0,
    professional_status: 1,
    qualifications: 2,
    training_and_cpds: 9,
    professional_body_memberships: 12,
    employment_history: 3,
    personal_statement: 4,
    catholic: 10,
    non_catholic: 11,
    referees: 5,
    equal_opportunities: 6,
    ask_for_support: 7,
    declarations: 8,
    upload_application_form: 13,
  }

  array_enum imported_steps: {
    personal_details: 0,
    professional_status: 1,
    qualifications: 2,
    training_and_cpds: 9,
    professional_body_memberships: 12,
    employment_history: 3,
    personal_statement: 4,
    catholic: 10,
    non_catholic: 11,
    referees: 5,
    equal_opportunities: 6,
    ask_for_support: 7,
    declarations: 8,
  }

  array_enum in_progress_steps: {
    qualifications: 0,
    employment_history: 1,
    personal_details: 2,
    professional_status: 3,
    training_and_cpds: 4,
    professional_body_memberships: 12,
    referees: 5,
    equal_opportunities: 6,
    personal_statement: 7,
    declarations: 8,
    ask_for_support: 9,
    catholic: 10,
    non_catholic: 11,
  }

  INTERVIEWING_TARGETS = %w[unsuccessful_interview offered withdrawn].freeze
  # hash of valid state transitions - input state to output
  # rubocop:disable Layout/HashAlignment
  STATUS_TRANSITIONS = {
    nil            => %w[draft],
    "draft"        => %w[submitted],
    "submitted"    => %w[unsuccessful shortlisted interviewing offered withdrawn],
    # reviewed is being phased out and is here to support existing data
    "reviewed"     => %w[unsuccessful shortlisted interviewing offered withdrawn],
    "shortlisted"  => %w[unsuccessful interviewing offered withdrawn],
    "interviewing" => INTERVIEWING_TARGETS,
    "offered"      => %w[declined withdrawn],
    "unsuccessful" => %w[rejected],
  }.freeze
  # rubocop:enable Layout/HashAlignment

  # If you want to add a status, be sure to add a `status_at` column to the `job_applications` table
  enum :status, { draft: 0,
                  submitted: 1,
                  reviewed: 2,
                  shortlisted: 3,
                  unsuccessful: 4,
                  withdrawn: 5,
                  interviewing: 6,
                  offered: 7,
                  declined: 8,
                  unsuccessful_interview: 9,
                  rejected: 10 }, default: 0
  enum :online_checks, { yes: 0, no: 1, not_doing: 2 }, default: :no
  array_enum working_patterns: { full_time: 0, part_time: 100, job_share: 101 }

  # end of the road statuses for job application we cannot further update status at the point
  TERMINAL_STATUSES = (statuses.keys.map(&:to_s) - STATUS_TRANSITIONS.keys).freeze
  INACTIVE_STATUSES = (%w[draft] + TERMINAL_STATUSES).freeze

  PRE_SHORTLIST_STATUSES = %w[submitted reviewed].freeze
  CHECKS_STAGE_STATUSES = (%w[interviewing] + INTERVIEWING_TARGETS + INTERVIEWING_TARGETS.flat_map { |st| STATUS_TRANSITIONS.fetch(st, []) }).uniq - %w[withdrawn]

  RELIGIOUS_REFERENCE_TYPES = { religious_referee: 1, baptism_certificate: 2, baptism_date: 3, no_religious_referee: 4 }.freeze

  enum :religious_reference_type, RELIGIOUS_REFERENCE_TYPES

  has_encrypted :first_name, :last_name, :previous_names, :street_address, :city, :postcode,
                :phone_number, :teacher_reference_number, :national_insurance_number,
                :support_needed_details, :close_relationships_details,
                :further_instructions, :rejection_reasons, :gaps_in_employment_details,
                :faith, :place_of_worship, :baptism_address, :ethos_and_aims,
                :religious_referee_name, :religious_referee_address, :religious_referee_role,
                :religious_referee_email, :religious_referee_phone
  has_encrypted :baptism_date, type: :date

  include EncryptedFieldsPlaintextMirror

  has_rich_text :personal_statement_richtext

  belongs_to :jobseeker
  belongs_to :vacancy

  has_many :notes, dependent: :destroy
  has_many :qualifications, dependent: :destroy
  has_many :conversations, dependent: :destroy

  has_many :employments, dependent: :destroy
  has_many :jobs, -> { where(employment_type: :job) }, class_name: "Employment"
  has_many :employment_breaks, -> { where(employment_type: :break) }, class_name: "EmploymentBreak"
  has_many :education_gaps, -> { where(employment_type: :education_gap) }, class_name: "EducationGap"

  has_many :referees, dependent: :destroy
  has_many :training_and_cpds, dependent: :destroy
  has_many :professional_body_memberships, dependent: :destroy

  has_many :feedbacks, dependent: :destroy, inverse_of: :job_application
  has_one :self_disclosure_request, dependent: :destroy
  has_one :self_disclosure, through: :self_disclosure_request

  has_one :religious_reference_request, dependent: :destroy
  has_one :pre_employment_check_set, dependent: :destroy

  has_noticed_notifications

  scope :submitted_yesterday, -> { submitted.where("DATE(submitted_at) = ?", Date.yesterday) }
  scope :after_submission, -> { where.not(status: :draft) }
  scope :draft, -> { where(status: "draft") }

  scope :within_jobseeker_retention_period, -> { where(updated_at: 12.months.ago..) }
  scope :within_hiring_staff_retention_period, -> { where(updated_at: 6.months.ago..) }

  validates :email_address, email_address: true, if: -> { email_address_changed? } # Allows data created prior to validation to still be valid

  has_one_attached :baptism_certificate, service: :azure_storage_documents

  validate :status_transition, if: -> { status_changed? }

  def self.next_statuses(from_status)
    STATUS_TRANSITIONS.fetch(from_status, [])
  end

  def terminal_status?
    status.in?(TERMINAL_STATUSES)
  end

  def active_status?
    INACTIVE_STATUSES.exclude?(status)
  end

  # From interviewing onwards (interviewing, unsuccessful_interview, offered, declined), publishers
  # can carry out pre-interview and pre-employment checks
  def checks_stage_reached?
    status.in?(CHECKS_STAGE_STATUSES)
  end

  def name
    "#{first_name} #{last_name}"
  end

  def uploaded_file
    nil
  end

  def uploaded_file_scan_safe?
    uploaded_file.nil? || uploaded_file.malware_scan_clean?
  end

  def submit!
    submitted!

    registered_publisher_user = vacancy.find_publisher_by_contact_email

    if registered_publisher_user
      Publishers::JobApplicationReceivedNotifier.with(vacancy: vacancy, job_application: self).deliver(registered_publisher_user)
    end
    Jobseekers::JobApplicationMailer.application_submitted(self).deliver_later
  end

  def for_a_teaching_role?
    vacancy.job_roles.intersect?(%w[teacher headteacher deputy_headteacher assistant_headteacher
                                    head_of_year_or_phase head_of_department_or_curriculum sendco])
  end

  def allow_edit?
    !deadline_passed? && draft?
  end

  def deadline_passed?
    draft? && vacancy&.expired?
  end

  def unexplained_employment_gaps
    @unexplained_employment_gaps ||= Jobseekers::JobApplications::EmploymentGapFinder.new(self).significant_gaps
  end

  def fill_in_report_and_reset_attributes!
    fill_in_report
    reset_equal_opportunities_attributes
    save!
  end

  def application_failed?
    status.in? %w[unsuccessful_interview unsuccessful rejected]
  end

  def can_jobseeker_send_message?
    conversations.any? ? can_jobseeker_reply_to_message? : can_jobseeker_initiate_message?
  end

  def can_jobseeker_initiate_message?
    status.in? %w[interviewing unsuccessful_interview offered declined]
  end

  def can_jobseeker_reply_to_message?
    status.in? %w[submitted shortlisted interviewing unsuccessful_interview offered declined]
  end

  def can_publisher_send_message?
    case status
    when "withdrawn"
      false
    else
      true
    end
  end

  def can_be_withdrawn?
    self.class.next_statuses(status).include?("withdrawn")
  end

  def hide_personal_details?
    vacancy.anonymise_applications? && status.in?(PRE_SHORTLIST_STATUSES)
  end

  def address
    [street_address, city, postcode, country].compact_blank
  end

  def remove_baptism_certificate
    baptism_certificate.purge_later
    update!(
      religious_reference_type: nil,
      completed_steps: completed_steps - %w[catholic],
      in_progress_steps: (in_progress_steps + %w[catholic]).uniq,
    )
  end

  private

  def update_conversation_searchable_content
    conversations.find_each(&:update_searchable_content)
  end

  def status_transition
    from, to = changes[:status]

    if self.class.next_statuses(from).exclude?(to)
      errors.add(:status, "Invalid status transition from: #{from} to: #{to}")
    end
  end

  # predicate method used to ignore the automatic update of `offered_at` and `declined_at` as the are manually entered by publishers
  def ignore_manually_set_timestamps?
    %w[interviewing offered declined].exclude?(status)
  end

  def update_status_timestamp
    self["#{status}_at"] = Time.current
  end

  def update_online_checks_timestamp
    self.online_checks_updated_at = Time.current
  end

  def anonymise_equal_opportunities_fields
    EqualOpportunitiesReportUpdateJob.perform_later(id)
  end

  def fill_in_report
    report = vacancy.equal_opportunities_report || vacancy.build_equal_opportunities_report
    Jobseekers::JobApplication::EqualOpportunitiesForm.storable_fields.each do |attr|
      attr_value = public_send(attr)
      next unless attr_value.present?

      if attr.ends_with?("_description")
        attr_name = attr.to_s.split("_").first
        report.public_send(:"#{attr_name}_other_descriptions") << attr_value
      else
        report.increment("#{attr}_#{attr_value}")
      end
    end
    report.increment(:total_submissions)
    report.save
  end

  def reset_equal_opportunities_attributes
    Jobseekers::JobApplication::EqualOpportunitiesForm.storable_fields.each { |attr| self[attr] = "" }
  end

  def reset_support_needed_details
    self[:support_needed_details] = "" unless is_support_needed?
  end

  def reset_previous_names
    self.previous_names = nil if has_previous_names == false
  end
end
# rubocop:enable Metrics/ClassLength
