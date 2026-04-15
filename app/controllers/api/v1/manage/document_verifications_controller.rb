module Api
  module V1
    module Manage
      class DocumentVerificationsController < Api::BaseController
        before_action -> { authorize!("employee_document", "read", scope: "department") }, only: [ :index, :show, :compliance_report ]
        before_action -> { authorize!("employee_document", "verify") }, only: [ :verify, :reject ]
        before_action :set_document, only: [ :show, :verify, :reject ]

        def index
          docs = EmployeeDocument.includes(employee: [ :designation, :department ], attachment: [ :uploaded_by ], document_requirement: [], verified_by: []).order(created_at: :desc)

          scope = authorization_scope("employee_document", "read")
          case scope
          when "department"
            my_dept = current_user.employee&.department_id
            emp_ids = Employee.in_department(my_dept).pluck(:id)
            docs = docs.where(employee_id: emp_ids)
          end

          docs = docs.where(status: params[:status]) if params[:status].present?
          docs = docs.where(document_type: params[:document_type]) if params[:document_type].present?

          render_success(documents: docs.map { |d| EmployeeDocumentSerializer.detailed(d) })
        end

        def show
          render_success(document: EmployeeDocumentSerializer.detailed(@document))
        end

        def verify
          DocumentCollectionService.verify(employee_document: @document, user: current_user)
          render_success(message: "Document verified", document: EmployeeDocumentSerializer.detailed(@document.reload))
        rescue DocumentCollectionService::DocumentError => e
          render_error(e.message, status: :unprocessable_entity)
        end

        def reject
          DocumentCollectionService.reject(employee_document: @document, user: current_user, reason: params[:reason])
          render_success(message: "Document rejected", document: EmployeeDocumentSerializer.detailed(@document.reload))
        rescue DocumentCollectionService::DocumentError => e
          render_error(e.message, status: :unprocessable_entity)
        end

        def compliance_report
          report = DocumentCollectionService.bulk_compliance(department_id: params[:department_id])
          render_success(compliance: report)
        end

        private

        def set_document
          @document = EmployeeDocument.find(params[:id])
        end
      end
    end
  end
end
