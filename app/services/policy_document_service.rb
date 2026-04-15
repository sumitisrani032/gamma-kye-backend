class PolicyDocumentService
  class PolicyError < StandardError; end

  class << self
    def create(params:, attachment_id:, user:)
      PolicyDocument.create!(
        params.merge(attachment_id: attachment_id, published_by: user, status: "draft", version_number: 1)
      )
    end

    def publish(policy_document:, user:)
      raise PolicyError, "Only draft policies can be published" unless policy_document.status == "draft"

      ActiveRecord::Base.transaction do
        policy_document.update!(status: "published", published_at: Time.current, published_by: user)

        if policy_document.acknowledgement_required
          create_acknowledgements(policy_document)
        end

        notify_employees(policy_document)
      end
    end

    def archive(policy_document:)
      raise PolicyError, "Only published policies can be archived" unless policy_document.published?
      policy_document.update!(status: "archived")
    end

    def new_version(policy_document:, attachment_id:, user:, params: {})
      raise PolicyError, "Only published or archived policies can be versioned" if policy_document.status == "draft"

      ActiveRecord::Base.transaction do
        archive(policy_document: policy_document) if policy_document.published?

        PolicyDocument.create!(
          tenant: Current.tenant,
          title: policy_document.title,
          category: policy_document.category,
          description: params[:description] || policy_document.description,
          acknowledgement_required: params.fetch(:acknowledgement_required, policy_document.acknowledgement_required),
          applicable_to: params.fetch(:applicable_to, policy_document.applicable_to),
          applicable_ids: params.fetch(:applicable_ids, policy_document.applicable_ids),
          effective_date: params[:effective_date],
          attachment_id: attachment_id,
          published_by: user,
          status: "draft",
          version_number: policy_document.version_number + 1,
          previous_version_id: policy_document.id
        )
      end
    end

    private

    def create_acknowledgements(policy_document)
      employees = applicable_employees(policy_document)

      records = employees.map do |emp|
        {
          id: SecureRandom.uuid,
          tenant_id: Current.tenant.id,
          policy_document_id: policy_document.id,
          employee_id: emp.id,
          status: "pending",
          created_at: Time.current,
          updated_at: Time.current
        }
      end

      PolicyAcknowledgement.insert_all(records) if records.any?
    end

    def notify_employees(policy_document)
      applicable_employees(policy_document).each do |emp|
        NotificationService.notify(
          user: emp.user,
          title: "New policy published: #{policy_document.title}",
          body: policy_document.acknowledgement_required ?
            "Please review and acknowledge '#{policy_document.title}'." :
            "A new policy '#{policy_document.title}' has been published.",
          type: "info",
          reference_type: "PolicyDocument",
          reference_id: policy_document.id
        )
      end
    end

    def applicable_employees(policy_document)
      employees = Employee.active

      case policy_document.applicable_to
      when "department"
        employees.where(department_id: policy_document.applicable_ids)
      when "location"
        employees.where(location_id: policy_document.applicable_ids)
      when "grade"
        employees.where(grade_id: policy_document.applicable_ids)
      else
        employees
      end
    end
  end
end
