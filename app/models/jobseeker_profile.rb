class JobseekerProfile < ApplicationRecord
  include ProfileSection

  belongs_to :jobseeker

  has_one :personal_details, dependent: :destroy

  delegate :first_name, :last_name, to: :personal_details, allow_nil: true
  delegate :email, to: :jobseeker

  self.ignored_columns += %i[active requested_hidden_profile]

  enum :qualified_teacher_status, { yes: 0, no: 1, on_track: 2, non_teacher: 3 }

  has_encrypted :teacher_reference_number

  has_rich_text :about_you_richtext

  validates :about_you_richtext, presence: true, on: :about_you
  validates :about_you_words, length: { maximum: 1500 }, if: -> { about_you_richtext.present? }, on: :about_you

  validates :jobseeker, uniqueness: true

  # TODO: - drop jobseeker_profile_excluded_organisations table

  def about_you
    about_you_richtext.presence || self[:about_you]
  end

  before_save do |profile|
    unless profile.qualified_teacher_status == "yes"
      profile.qualified_teacher_status_year = nil
      profile.qts_age_range_and_subject = nil
    end

    if profile.is_statutory_induction_complete
      profile.statutory_induction_complete_details = nil
    end
  end

  def self.jobseeker(record)
    record.jobseeker
  end

  def needs_visa_for_uk?
    personal_details.present? && !personal_details.has_right_to_work_in_uk?
  end

  def full_name
    [first_name, last_name].join(" ").presence || "Jobseeker"
  end

  private

  def about_you_words
    # '-' allows one-way street to be one word
    about_you_richtext.to_plain_text.scan(/(\w|-)+/)
  end
end
