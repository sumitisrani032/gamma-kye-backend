class EmployeePersonalDetailSerializer
  def self.basic(detail)
    { id: detail.id,
      current_address: detail.current_address, current_city: detail.current_city,
      current_state: detail.current_state, current_country: detail.current_country, current_pincode: detail.current_pincode,
      permanent_address: detail.permanent_address, permanent_city: detail.permanent_city,
      permanent_state: detail.permanent_state, permanent_country: detail.permanent_country, permanent_pincode: detail.permanent_pincode,
      emergency_contact_name: detail.emergency_contact_name, emergency_contact_phone: detail.emergency_contact_phone,
      emergency_contact_relation: detail.emergency_contact_relation,
      pan_number: detail.pan_number, aadhaar_number: detail.aadhaar_number,
      passport_number: detail.passport_number, passport_expiry: detail.passport_expiry, uan_number: detail.uan_number }
  end
end
