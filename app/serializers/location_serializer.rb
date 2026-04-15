class LocationSerializer
  def self.basic(location)
    { id: location.id, name: location.name, code: location.code, city: location.city,
      state: location.state, country: location.country, timezone: location.timezone,
      is_headquarters: location.is_headquarters, status: location.status }
  end

  def self.detailed(location)
    basic(location).merge(address: location.address, pincode: location.pincode,
      latitude: location.latitude, longitude: location.longitude, created_at: location.created_at)
  end
end
