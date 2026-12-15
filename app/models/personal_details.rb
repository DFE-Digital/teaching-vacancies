class PersonalDetails < ApplicationRecord
  belongs_to :jobseeker_profile

  has_encrypted :first_name, :last_name

  include EncryptedFieldsPlaintextMirror

  validates :jobseeker_profile, uniqueness: true

  validates :first_name, :last_name, presence: true
  validates :has_right_to_work_in_uk, inclusion: { in: [true, false] }
  validates :has_previous_names, inclusion: { in: [true, false] }
  validates :previous_names, presence: true, if: :has_previous_names?

  before_save { self.previous_names = nil unless has_previous_names? }

  self.ignored_columns += %i[phone_number_provided phone_number_ciphertext completed_steps]
end
