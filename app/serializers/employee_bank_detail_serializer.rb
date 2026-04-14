class EmployeeBankDetailSerializer
  def self.basic(detail)
    { id: detail.id, bank_name: detail.bank_name, branch_name: detail.branch_name,
      account_number: detail.account_number, ifsc_code: detail.ifsc_code,
      account_type: detail.account_type, is_primary: detail.is_primary, status: detail.status }
  end
end
