class PolicyAcknowledgementService
  class << self
    def acknowledge(acknowledgement:, ip_address: nil)
      raise StandardError, "Already acknowledged" if acknowledgement.status == "acknowledged"

      acknowledgement.acknowledge!(ip_address: ip_address)

      NotificationService.notify(
        user: acknowledgement.employee.user,
        title: "Policy acknowledged",
        body: "You have acknowledged '#{acknowledgement.policy_document.title}'.",
        type: "info",
        reference_type: "PolicyDocument",
        reference_id: acknowledgement.policy_document_id
      )
    end

    def bulk_remind(policy_document:)
      pending = policy_document.acknowledgements.pending.includes(employee: :user)

      pending.each do |ack|
        NotificationService.notify(
          user: ack.employee.user,
          title: "Reminder: Policy acknowledgement pending",
          body: "Please review and acknowledge '#{policy_document.title}'.",
          type: "warning",
          reference_type: "PolicyDocument",
          reference_id: policy_document.id
        )
      end

      { reminded: pending.count }
    end

    def compliance_report(policy_document:)
      acks = policy_document.acknowledgements.includes(employee: [ :designation, :department ])

      {
        policy: { id: policy_document.id, title: policy_document.title, version: policy_document.version_number },
        stats: policy_document.acknowledgement_stats,
        acknowledged: acks.acknowledged.map { |a| serialize_ack(a) },
        pending: acks.pending.map { |a| serialize_ack(a) }
      }
    end

    private

    def serialize_ack(ack)
      {
        employee_id: ack.employee_id,
        employee_name: ack.employee.full_name,
        department: ack.employee.department&.name,
        designation: ack.employee.designation&.name,
        status: ack.status,
        acknowledged_at: ack.acknowledged_at
      }
    end
  end
end
