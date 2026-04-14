module Api
  module V1
    class PolicyDocumentsController < Api::BaseController
      # Employee-facing: view published policies + acknowledge

      def index
        employee = current_user.employee
        policies = PolicyDocument.active.includes(:attachment, :acknowledgements)

        # Filter to applicable policies
        if employee
          policies = policies.select { |p| p.applicable_to_employee?(employee) }
        end

        render_success(
          policy_documents: policies.map { |p|
            ack = employee ? p.acknowledgements.find_by(employee: employee) : nil
            PolicyDocumentSerializer.employee_view(p, ack)
          }
        )
      end

      def show
        policy = PolicyDocument.find(params[:id])
        employee = current_user.employee
        ack = employee ? policy.acknowledgements.find_by(employee: employee) : nil

        render_success(policy_document: PolicyDocumentSerializer.employee_view(policy, ack))
      end

      def acknowledge
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        policy = PolicyDocument.find(params[:id])
        ack = policy.acknowledgements.find_by!(employee: employee)

        PolicyAcknowledgementService.acknowledge(acknowledgement: ack, ip_address: request.remote_ip)

        render_success(message: "Policy acknowledged")
      rescue ActiveRecord::RecordNotFound
        render_error("No acknowledgement pending for this policy", status: :not_found)
      end

      def pending_acknowledgements
        employee = current_user.employee
        return render_success(pending: []) unless employee

        pending = PolicyAcknowledgement.pending.where(employee: employee)
                    .includes(policy_document: :attachment)

        render_success(
          pending: pending.map { |ack|
            PolicyDocumentSerializer.employee_view(ack.policy_document, ack)
          }
        )
      end
    end
  end
end
