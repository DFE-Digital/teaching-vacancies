# frozen_string_literal: true

module Publishers
  module Vacancies
    class BaseController < Publishers::BaseController
      helper_method :vacancy, :vacancies
      attr_reader :vacancy

      private

      def set_vacancy
        # Scope to internal vacancies to disallow editing of external ones
        id = params[:job_id].presence || params[:id]
        @vacancy = vacancies.find_by(id:) || accessible_drafts.find(id)
      end

      # Drafts can fall outside the current organisation's vacancies when they have no location yet,
      # or when the publisher has set the location to another of their organisations.
      def accessible_drafts
        DraftVacancy.where(publisher: current_publisher).or(DraftVacancy.where(publisher_organisation: current_organisation))
      end

      def vacancies
        @vacancies ||= current_organisation.all_internal_vacancies
      end

      def update_google_index(job)
        url = job_url(job)
        UpdateGoogleIndexQueueJob.perform_later(url)
      end
    end
  end
end
