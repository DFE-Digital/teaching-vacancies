# Plain text copies of the Lockbox encrypted attributes, see ADR 0017.
#
# The boolean columns must stay nullable: they copy values where unanswered differs from false.
# One statement per column, so the method is long.
# rubocop:disable-next Rails/ThreeStateBooleanColumn, Metrics/MethodLength, Metrics/BlockLength
class AddPlaintextColumnsForEncryptedFields < ActiveRecord::Migration[8.1]
  def change
    # Adding nullable columns without a default only changes table metadata. online_migrations
    # cannot look inside change_table, which is used to alter each table once.
    safety_assured do
      change_table :employments, bulk: true do |t|
        t.text :organisation_plaintext
        t.text :job_title_plaintext
        t.text :main_duties_plaintext
      end

      change_table :job_applications, bulk: true do |t|
        t.text :first_name_plaintext
        t.text :last_name_plaintext
        t.text :previous_names_plaintext
        t.text :street_address_plaintext
        t.text :city_plaintext
        t.text :postcode_plaintext
        t.text :phone_number_plaintext
        t.text :teacher_reference_number_plaintext
        t.text :national_insurance_number_plaintext
        t.text :support_needed_details_plaintext
        t.text :close_relationships_details_plaintext
        t.text :further_instructions_plaintext
        t.text :rejection_reasons_plaintext
        t.text :gaps_in_employment_details_plaintext
        t.text :faith_plaintext
        t.text :place_of_worship_plaintext
        t.text :baptism_address_plaintext
        t.text :ethos_and_aims_plaintext
        t.text :religious_referee_name_plaintext
        t.text :religious_referee_address_plaintext
        t.text :religious_referee_role_plaintext
        t.text :religious_referee_email_plaintext
        t.text :religious_referee_phone_plaintext
        t.date :baptism_date_plaintext
      end

      change_table :job_references, bulk: true do |t|
        t.date :employment_start_date_plaintext
        t.date :employment_end_date_plaintext
        t.text :punctuality_plaintext
        t.text :working_relationships_plaintext
        t.text :customer_care_plaintext
        t.text :adapt_to_change_plaintext
        t.text :deal_with_conflict_plaintext
        t.text :prioritise_workload_plaintext
        t.text :team_working_plaintext
        t.text :communication_plaintext
        t.text :problem_solving_plaintext
        t.text :general_attitude_plaintext
        t.text :technical_competence_plaintext
        t.text :leadership_plaintext
        t.text :under_investigation_details_plaintext
        t.text :warning_details_plaintext
        t.text :unable_to_undertake_reason_plaintext
        t.boolean :under_investigation_plaintext
        t.boolean :warnings_plaintext
        t.boolean :allegations_plaintext
        t.boolean :not_fit_to_practice_plaintext
        t.boolean :able_to_undertake_role_plaintext
        t.text :how_do_you_know_the_candidate_plaintext
        t.text :reason_for_leaving_plaintext
        t.text :would_reemploy_current_reason_plaintext
        t.text :would_reemploy_any_reason_plaintext
      end

      change_table :jobseekers, bulk: true do |t|
        t.text :last_sign_in_ip_plaintext
        t.text :current_sign_in_ip_plaintext
      end

      change_table :jobseeker_profiles, bulk: true do |t|
        t.text :teacher_reference_number_plaintext
      end

      change_table :personal_details, bulk: true do |t|
        t.text :first_name_plaintext
        t.text :last_name_plaintext
      end

      change_table :publishers, bulk: true do |t|
        t.text :family_name_plaintext
        t.text :given_name_plaintext
      end

      change_table :qualifications, bulk: true do |t|
        t.text :finished_studying_details_plaintext
      end

      change_table :references, bulk: true do |t|
        t.text :name_plaintext
        t.text :job_title_plaintext
        t.text :organisation_plaintext
        t.text :email_plaintext
        t.text :phone_number_plaintext
      end

      change_table :self_disclosures, bulk: true do |t|
        t.text :name_plaintext
        t.text :previous_names_plaintext
        t.text :address_line_1_plaintext
        t.text :address_line_2_plaintext
        t.text :city_plaintext
        t.text :country_plaintext
        t.text :postcode_plaintext
        t.text :phone_number_plaintext
        t.date :date_of_birth_plaintext
        t.boolean :has_unspent_convictions_plaintext
        t.boolean :has_spent_convictions_plaintext
        t.boolean :is_barred_plaintext
        t.boolean :has_been_referred_plaintext
        t.boolean :is_known_to_children_services_plaintext
        t.boolean :has_been_dismissed_plaintext
        t.boolean :has_been_disciplined_plaintext
        t.boolean :has_been_disciplined_by_regulatory_body_plaintext
        t.boolean :agreed_for_processing_plaintext
        t.boolean :agreed_for_criminal_record_plaintext
        t.boolean :agreed_for_organisation_update_plaintext
        t.boolean :true_and_complete_plaintext
        t.boolean :agreed_for_information_sharing_plaintext
      end
    end
  end
end
