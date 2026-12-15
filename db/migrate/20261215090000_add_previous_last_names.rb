class AddPreviousLastNames < ActiveRecord::Migration[8.1]
  # nil means the jobseeker has not answered the question yet
  def change
    add_column :job_applications, :has_previous_names, :boolean # rubocop:disable Rails/ThreeStateBooleanColumn
    add_column :personal_details, :has_previous_names, :boolean # rubocop:disable Rails/ThreeStateBooleanColumn
    add_column :personal_details, :previous_names, :text
  end
end
