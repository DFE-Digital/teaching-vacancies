class Geocoding
  # A place or postcode returned by the Ordnance Survey Names API.
  class Place
    extend Forwardable

    # Place types from most to least important, compared with `normalise` as the API may spell them with spaces or
    # underscores. Ordnance Survey uses "Other Settlement" and "Suburban Area" for large places such as Clapham,
    # Hackney or Brixton, so they rank above villages and hamlets. Unknown types rank last.
    LOCAL_TYPE_TIERS = [%w[city], %w[town], %w[suburbanarea othersettlement], %w[village], %w[hamlet]].freeze
    TOWN_LOCAL_TYPES = %w[town city].freeze
    MINOR_LOCAL_TYPES = %w[village hamlet].freeze
    TOWN_TIER = LOCAL_TYPE_TIERS.index(%w[town])
    MINOR_TIER = LOCAL_TYPE_TIERS.index(%w[village])
    LONDON_REGION = "London".freeze

    # Text as compared between searches and places: ignoring case, spaces and punctuation.
    def self.normalise(text)
      text.to_s.downcase.gsub(/[^[:alnum:]]/, "")
    end

    def_delegator :@result, :coordinates

    def initialize(result)
      @result = result
    end

    def name
      data["NAME1"].to_s
    end

    def named?(text)
      self.class.normalise(name) == self.class.normalise(text)
    end

    # What tells apart two results for the same place.
    def key
      data.values_at("NAME1", "GEOMETRY_X", "GEOMETRY_Y")
    end

    def postcode?
      local_type == "postcode"
    end

    def town?
      TOWN_LOCAL_TYPES.include?(local_type)
    end

    # A village or hamlet.
    def minor?
      MINOR_LOCAL_TYPES.include?(local_type)
    end

    def london?
      data["REGION"] == LONDON_REGION
    end

    def in_england?
      data["COUNTRY"] == "England"
    end

    # How a place ranks against others with the same name: the most important type wins, then London, then the
    # largest. Ordnance Survey has no population, so the size of a place's bounding box stands in for how prominent it is.
    def prominence
      [importance, london? ? 0 : 1, -bounding_box_area]
    end

    # The fields that can describe where the place is, as in "Clapham, London".
    def location_fields
      data.values_at("NAME1", "DISTRICT_BOROUGH", "COUNTY_UNITARY", "REGION").compact
    end

    # What can follow the name in a suggestion. London places are known as "…, London". Otherwise the district comes
    # before the county: a partial search may not return every place with the name, and the narrower the qualifier, the
    # less likely an unseen one shares it. A qualifier repeating the name ("Ashford, Ashford") is skipped.
    def qualifiers
      [london? ? LONDON_REGION : nil, data["DISTRICT_BOROUGH"], data["COUNTY_UNITARY"], data["REGION"]]
        .compact.uniq.reject { |qualifier| named?(qualifier) }
    end

    private

    def data
      @result.data
    end

    def local_type
      self.class.normalise(data["LOCAL_TYPE"])
    end

    # A place in London ranks at least as a town, and wins ties: most searches for an ambiguous name such as Acton or
    # Sutton mean the London one, which is also what Google returns.
    def importance
      tier = LOCAL_TYPE_TIERS.index { |types| types.include?(local_type) } || LOCAL_TYPE_TIERS.size
      london? && tier < MINOR_TIER ? [tier, TOWN_TIER].min : tier
    end

    def bounding_box_area
      (data["MBR_XMAX"].to_f - data["MBR_XMIN"].to_f) * (data["MBR_YMAX"].to_f - data["MBR_YMIN"].to_f)
    end
  end
end
