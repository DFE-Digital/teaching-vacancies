class MapComponent < ApplicationComponent
  def initialize(markers:, marker: {}, polygon: nil, point: nil, radius: nil, classes: [], html_attributes: {})
    super(classes: classes, html_attributes: html_attributes)

    @markers = markers
    @marker = marker
    @polygon = polygon
    @point = point
    @radius = radius
  end

  private

  def marker_attributes(marker)
    {
      "data-map-target" => "marker",
      "data-marker-type" => @marker[:type],
      "data-id" => marker[:id],
      "data-parent-id" => marker[:parent_id],
      "data-campus-id" => marker[:campus_id],
      "data-point" => marker[:geopoint],
    }.compact
  end

  def radius
    @polygon.nil? && @radius ? @radius : nil
  end

  def default_classes
    %w[map-component]
  end

  def render?
    @markers.any? { |marker| marker[:geopoint] }
  end
end
