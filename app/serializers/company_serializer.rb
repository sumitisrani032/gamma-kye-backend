class CompanySerializer
  def self.basic(company)
    { id: company.id, name: company.name, legal_name: company.legal_name, city: company.city,
      state: company.state, country: company.country, is_primary: company.is_primary, status: company.status }
  end

  def self.detailed(company)
    basic(company).merge(registration_number: company.registration_number, tax_id: company.tax_id,
      address: company.address, pincode: company.pincode, phone: company.phone, email: company.email,
      website: company.website, logo_url: company.logo_url, incorporation_date: company.incorporation_date,
      created_at: company.created_at)
  end
end
