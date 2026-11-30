module Publishers
  module AtsApi
    module OrganisationFetcher
      InvalidOrganisationError = Class.new(StandardError)

      def fetch_organisations(school_params)
        return [] unless school_params

        trust = find_trust(school_params[:trust_uid])
        schools = find_schools(trust, school_params[:school_urns]&.compact)

        validate_organisations!(trust, schools, school_params[:school_urns])

        schools.presence&.to_a || [trust]
      end

      private

      def find_trust(trust_uid)
        SchoolGroup.trusts.kept.find_by(uid: trust_uid) if trust_uid.present?
      end

      def find_schools(trust, school_urns)
        # Without URNs, where(urn: nil) would match every trust and local authority
        return ::Organisation.none if school_urns.blank?

        if trust
          trust.schools.eligible_for_external_publishing.where(urn: school_urns)
        else
          ::Organisation.eligible_for_external_publishing.where(urn: school_urns)
        end
      end

      def validate_organisations!(trust, schools, school_urns)
        if no_valid_organisations?(trust, schools, school_urns)
          raise InvalidOrganisationError, "No valid organisations found"
        end

        validate_school_types!(schools)
      end

      def no_valid_organisations?(trust, schools, school_urns)
        (schools.blank? && trust.blank?) ||
          (trust.present? && school_urns.present? && schools.blank?)
      end

      def validate_school_types!(schools)
        excluded_school = schools.find { |school| school.detailed_school_type.in?(::Organisation::OUT_OF_SCOPE_DETAILED_SCHOOL_TYPES) }
        if excluded_school
          raise InvalidOrganisationError, "School type '#{excluded_school.detailed_school_type}' is not eligible to post vacancies"
        end
      end
    end
  end
end
