module Publishers
  class Publishers::BaseController < ApplicationController
    include LoginRequired

    before_action :mark_notification_as_read_if_present
    before_action :check_terms_and_conditions
    helper_method :current_user

    def check_terms_and_conditions
      redirect_to publishers_terms_and_conditions_path unless current_publisher.accepted_terms_at?
    end

    private

    # Local authority publishers must choose which of their schools they manage before seeing their jobs.
    def require_local_authority_to_choose_schools
      return unless current_organisation.local_authority?
      return if PublisherPreference.exists?(publisher: current_publisher, organisation: current_organisation)

      redirect_to new_publishers_publisher_preference_path
    end

    def mark_notification_as_read_if_present
      return if params[:notification_id].blank?

      notification = current_publisher.notifications.find_by(id: params[:notification_id])
      notification&.mark_as_read
    end
  end
end
