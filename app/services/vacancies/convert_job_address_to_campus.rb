# Moves a legacy free-text FE job address onto a saved campus of the vacancy's college.
class Vacancies::ConvertJobAddressToCampus
  def initialize(vacancy)
    @vacancy = vacancy
  end

  def call
    return false if vacancy.job_address_line1.blank? || college.nil?

    campus = find_or_create_campus
    return false unless campus.persisted?

    move_vacancy_to(campus)
  end

  private

  attr_reader :vacancy

  def college
    @college ||= vacancy.organisations.find(&:fe_college?)
  end

  def move_vacancy_to(campus)
    main_site_ids = vacancy.main_site_organisation_ids - [college.id]
    vacancy.assign_attributes(Vacancy::JOB_ADDRESS_FIELDS.index_with(nil))
    vacancy.campuses << campus unless vacancy.campuses.include?(campus)
    vacancy.main_site_organisation_ids = main_site_ids
    vacancy.save!(touch: false, validate: false)
  end

  def find_or_create_campus
    college.campuses.kept.find_by(address_line1: vacancy.job_address_line1, postcode: vacancy.job_address_postcode) ||
      college.campuses.create(campus_attributes)
  end

  def campus_attributes
    {
      name: vacancy.job_address_line1,
      address_line1: vacancy.job_address_line1,
      address_line2: vacancy.job_address_line2,
      town: vacancy.job_address_town,
      county: vacancy.job_address_county,
      postcode: vacancy.job_address_postcode,
      geopoint: point_or_nil(vacancy.geolocation),
      uk_geopoint: point_or_nil(vacancy.uk_geolocation),
    }
  end

  def point_or_nil(geometry)
    geometry if geometry.respond_to?(:geometry_type) && geometry.geometry_type == RGeo::Feature::Point
  end
end
