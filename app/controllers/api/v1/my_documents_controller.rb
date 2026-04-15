module Api
  module V1
    class MyDocumentsController < Api::BaseController
      before_action :set_employee

      def index
        docs = @employee.documents.includes(:attachment, :document_requirement)
        render_success(documents: docs.map { |d| EmployeeDocumentSerializer.basic(d) })
      end

      def show
        doc = @employee.documents.find(params[:id])
        render_success(document: EmployeeDocumentSerializer.detailed(doc))
      end

      def requirements
        report = DocumentCollectionService.compliance_report(employee: @employee)
        render_success(requirements: report)
      end

      def create
        doc = DocumentCollectionService.submit(
          employee: @employee,
          document_requirement_id: params[:document_requirement_id],
          attachment_id: params[:attachment_id],
          document_name: params[:document_name],
          description: params[:description],
          expires_at: params[:expires_at]
        )

        render_created(message: "Document submitted", document: EmployeeDocumentSerializer.basic(doc))
      rescue DocumentCollectionService::DocumentError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      def update
        doc = @employee.documents.find(params[:id])

        unless doc.status == "rejected"
          return render_error("Only rejected documents can be re-uploaded", status: :unprocessable_entity)
        end

        doc = DocumentCollectionService.submit(
          employee: @employee,
          document_requirement_id: doc.document_requirement_id,
          attachment_id: params[:attachment_id],
          document_name: params[:document_name] || doc.document_name,
          description: params[:description],
          expires_at: params[:expires_at]
        )

        render_success(message: "Document re-submitted", document: EmployeeDocumentSerializer.basic(doc))
      rescue DocumentCollectionService::DocumentError => e
        render_error(e.message, status: :unprocessable_entity)
      end

      private

      def set_employee
        @employee = current_user.employee
        render_error("Employee profile not found", status: :not_found) unless @employee
      end
    end
  end
end
