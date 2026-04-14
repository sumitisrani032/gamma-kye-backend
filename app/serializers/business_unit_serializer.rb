class BusinessUnitSerializer
  def self.basic(bu)
    { id: bu.id, name: bu.name, code: bu.code, description: bu.description,
      company_id: bu.company_id, status: bu.status }
  end
end
