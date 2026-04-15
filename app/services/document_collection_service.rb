class DocumentCollectionService
  class DocumentError < StandardError; end

  class << self
    def submit(employee:, document_requirement_id:, attachment_id:, document_name:, description: nil, expires_at: nil)
      requirement = DocumentRequirement.find(document_requirement_id)

      # Replace rejected document or create new
      existing = employee.documents.for_requirement(requirement.id).first
      if existing && existing.status == "rejected"
        existing.update!(
          attachment_id: attachment_id,
          document_name: document_name,
          description: description,
          expires_at: expires_at,
          status: "pending",
          verified: false,
          rejection_reason: nil,
          verified_by: nil,
          verified_at: nil
        )
        doc = existing
      elsif existing && existing.status.in?(%w[pending verified])
        raise DocumentError, "Document already submitted for this requirement"
      else
        doc = EmployeeDocument.create!(
          tenant: Current.tenant,
          employee: employee,
          attachment_id: attachment_id,
          document_requirement: requirement,
          document_type: requirement.document_type,
          document_name: document_name,
          description: description,
          expires_at: expires_at,
          status: "pending"
        )
      end

      # Notify HR
      User.joins(:roles).where(roles: { name: "HR Manager", tenant_id: Current.tenant.id }).each do |hr_user|
        NotificationService.notify(
          user: hr_user,
          title: "Document submitted for verification",
          body: "#{employee.full_name} uploaded #{document_name} (#{requirement.name}).",
          type: "info",
          reference_type: "EmployeeDocument",
          reference_id: doc.id
        )
      end

      doc
    end

    def verify(employee_document:, user:)
      raise DocumentError, "Document is not pending" unless employee_document.status == "pending"

      employee_document.verify!(user)

      NotificationService.notify(
        user: employee_document.employee.user,
        title: "Document verified",
        body: "Your #{employee_document.document_name} has been verified.",
        type: "info",
        reference_type: "EmployeeDocument",
        reference_id: employee_document.id
      )
    end

    def reject(employee_document:, user:, reason:)
      raise DocumentError, "Document is not pending" unless employee_document.status == "pending"
      raise DocumentError, "Rejection reason is required" if reason.blank?

      employee_document.reject!(user, reason)

      NotificationService.notify(
        user: employee_document.employee.user,
        title: "Document rejected — re-upload required",
        body: "Your #{employee_document.document_name} was rejected. Reason: #{reason}",
        type: "warning",
        reference_type: "EmployeeDocument",
        reference_id: employee_document.id
      )
    end

    def on_workflow_complete(workflow_instance)
      doc = EmployeeDocument.find_by(id: workflow_instance.entity_id)
      return unless doc

      case workflow_instance.status
      when "approved" then verify(employee_document: doc, user: Current.user)
      when "rejected" then reject(employee_document: doc, user: Current.user, reason: "Rejected via workflow")
      end
    end

    def compliance_report(employee:)
      requirements = DocumentRequirement.active.select { |r| r.applicable_to_employee?(employee) }

      requirements.map do |req|
        doc = employee.documents.for_requirement(req.id).order(created_at: :desc).first

        {
          requirement: {
            id: req.id, name: req.name, document_type: req.document_type,
            is_mandatory: req.is_mandatory, has_expiry: req.has_expiry
          },
          submission: doc ? {
            id: doc.id, status: doc.status, document_name: doc.document_name,
            rejection_reason: doc.rejection_reason, verified_at: doc.verified_at,
            expires_at: doc.expires_at, created_at: doc.created_at
          } : nil,
          status: doc ? doc.status : "missing"
        }
      end
    end

    def bulk_compliance(department_id: nil)
      employees = Employee.active
      employees = employees.in_department(department_id) if department_id
      requirements = DocumentRequirement.active.mandatory

      employees.includes(:documents).map do |emp|
        applicable_reqs = requirements.select { |r| r.applicable_to_employee?(emp) }
        submitted = emp.documents.where(document_requirement_id: applicable_reqs.map(&:id))

        {
          employee: { id: emp.id, name: emp.full_name, department: emp.department&.name },
          total_required: applicable_reqs.size,
          submitted: submitted.count,
          verified: submitted.where(status: "verified").count,
          pending: submitted.where(status: "pending").count,
          rejected: submitted.where(status: "rejected").count,
          missing: applicable_reqs.size - submitted.count
        }
      end
    end
  end
end
