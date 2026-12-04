class Campus < ApplicationRecord
  include Discard::Model

  belongs_to :organisation
  has_many :vacancy_campuses, dependent: :destroy
  has_many :vacancies, through: :vacancy_campuses

  validates :name, :address_line1, :town, :postcode, presence: true

  before_save :geocode, if: :geocode_needed?

  scope :ordered, -> { order(:name) }

  def address
    [address_line1, address_line2, town, county, postcode].compact_blank.join(", ")
  end

  def name_and_address
    "#{name}, #{address}"
  end

  private

  def geocode_needed?
    return false if will_save_change_to_geopoint?

    geopoint.nil? || changed.intersect?(%w[address_line1 town postcode])
  end

  def geocode
    coordinates = Geocoding.new([address_line1, town, postcode].join(", ")).coordinates
    if coordinates == Geocoding::COORDINATES_NO_MATCH
      self.geopoint = nil
      self.uk_geopoint = nil
    else
      self.geopoint = GeoFactories::FACTORY_4326.point(coordinates.second, coordinates.first)
      self.uk_geopoint = GeoFactories.convert_wgs84_to_sr27700(geopoint)
    end
  end
end
