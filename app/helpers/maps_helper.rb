module MapsHelper
  def vacancy_organisations_map_markers(vacancy)
    vacancy.main_site_organisations.map { |organisation| map_marker(organisation, id: vacancy.id) } +
      vacancy.campuses.map { |campus| campus_map_marker(campus, id: vacancy.id) }
  end

  def organisation_map_marker(organisation)
    [map_marker(organisation)] + organisation.campuses.kept.ordered.map { |campus| campus_map_marker(campus) }
  end

  def organisation_map_can_be_displayed?(vacancy)
    return true unless vacancy.central_office?

    vacancy.organisation.geopoint.present?
  end

  private

  def map_marker(organisation, id: nil)
    {
      id: id,
      parent_id: organisation.id,
      geopoint: RGeo::GeoJSON.encode(organisation.geopoint)&.to_json,
    }.compact
  end

  def campus_map_marker(campus, id: nil)
    {
      id: id,
      parent_id: campus.organisation_id,
      campus_id: campus.id,
      geopoint: RGeo::GeoJSON.encode(campus.geopoint)&.to_json,
    }.compact
  end
end
