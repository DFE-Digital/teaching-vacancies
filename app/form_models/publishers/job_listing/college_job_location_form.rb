module Publishers
  module JobListing
    class CollegeJobLocationForm < JobListingForm
      NEW_CAMPUS = "new_campus".freeze
      NEW_CAMPUS_FIELDS = %i[new_campus_organisation_id
                             new_campus_name
                             new_campus_address_line1
                             new_campus_address_line2
                             new_campus_town
                             new_campus_county
                             new_campus_postcode].freeze

      attr_accessor :location_ids, :allowed_organisation_ids, *NEW_CAMPUS_FIELDS

      validates :location_ids, presence: true
      validates :new_campus_name, :new_campus_address_line1, :new_campus_town, :new_campus_postcode, presence: true, if: :new_campus?
      validates :new_campus_organisation_id, inclusion: { in: ->(form) { form.college_ids } }, if: :new_campus?

      class << self
        def fields
          [*NEW_CAMPUS_FIELDS, { location_ids: [] }]
        end

        def load_from_model(vacancy, current_publisher:)
          new(location_ids: vacancy.main_site_organisation_ids.map { |id| location_id(:organisation, id) } +
                            vacancy.campuses.map { |campus| location_id(:campus, campus.id) },
              allowed_organisation_ids: allowed_organisation_ids(vacancy, current_publisher))
        end

        def load_from_params(form_params, vacancy, current_publisher:)
          allowed_ids = allowed_organisation_ids(vacancy, current_publisher)
          allowed_campus_ids = Campus.kept.where(organisation_id: allowed_ids).pluck(:id)
          allowed_location_ids = allowed_ids.map { |id| location_id(:organisation, id) } +
            allowed_campus_ids.map { |id| location_id(:campus, id) } + [NEW_CAMPUS]

          new(form_params.merge(location_ids: Array(form_params[:location_ids]) & allowed_location_ids,
                                allowed_organisation_ids: allowed_ids))
        end

        def location_id(type, id)
          "#{type}:#{id}"
        end

        private

        # Match the organisations the page offers: the one the job is being listed for.
        def allowed_organisation_ids(vacancy, current_publisher)
          if vacancy&.publisher_organisation
            vacancy.publisher_organisation.all_organisation_ids
          else
            current_publisher&.organisations&.flat_map(&:all_organisation_ids) || []
          end
        end
      end

      def new_campus?
        Array(location_ids).include?(NEW_CAMPUS)
      end

      def college_ids
        @college_ids ||= School.colleges.where(id: allowed_organisation_ids).pluck(:id)
      end

      def new_campus_organisation_id
        @new_campus_organisation_id.presence || (college_ids.first if college_ids.one?)
      end

      def params_to_save
        campuses = Campus.where(id: selected_ids(:campus)).to_a
        campuses << create_new_campus if new_campus?
        main_site_ids = selected_ids(:organisation)
        organisation_ids = (main_site_ids + campuses.map(&:organisation_id)).uniq

        Vacancy::JOB_ADDRESS_FIELDS.index_with(nil)
          .merge(JobLocationForm.new(organisation_ids: organisation_ids).params_to_save)
          .merge(campuses: campuses, main_site_organisation_ids: main_site_ids)
      end

      private

      def selected_ids(type)
        prefix = "#{type}:"
        Array(location_ids).select { |id| id.start_with?(prefix) }.map { |id| id.delete_prefix(prefix) }
      end

      def create_new_campus
        Campus.create!(organisation_id: new_campus_organisation_id,
                       name: new_campus_name,
                       address_line1: new_campus_address_line1,
                       address_line2: new_campus_address_line2,
                       town: new_campus_town,
                       county: new_campus_county,
                       postcode: new_campus_postcode)
      end
    end
  end
end
