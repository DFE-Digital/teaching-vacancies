class Publishers::YourAccountsController < Publishers::BaseController
  # Publishers are asked to choose their schools (local authorities only) and complete their
  # organisation profile before they land on their account page after signing in.
  before_action :require_local_authority_to_choose_schools, only: %i[show], if: -> { params[:signing_in].present? }
  before_action :require_complete_profile, only: %i[show], if: -> { params[:signing_in].present? }

  def show
    @unread_notifications_count = current_publisher.notifications.unread.count
  end

  private

  def require_complete_profile
    redirect_to publishers_organisation_profile_incomplete_path(current_organisation) unless current_organisation.profile_complete?
  end
end
