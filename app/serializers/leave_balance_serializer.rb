class LeaveBalanceSerializer
  def self.basic(balance)
    { id: balance.id, leave_type: LeaveTypeSerializer.basic(balance.leave_type),
      year: balance.year, entitled: balance.entitled, accrued: balance.accrued,
      used: balance.used, carry_forwarded: balance.carry_forwarded,
      adjusted: balance.adjusted, balance: balance.balance }
  end
end
