module Api
  module V1
    module Manage
      class CompaniesController < Api::BaseController
        before_action -> { authorize!("company", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("company", "create") }, only: [ :create ]
        before_action -> { authorize!("company", "update") }, only: [ :update ]
        before_action -> { authorize!("company", "delete") }, only: [ :destroy ]
        before_action :set_company, only: [ :show, :update, :destroy ]

        def index
          companies = Company.all
          render_success(companies: companies.map { |c| CompanySerializer.basic(c) })
        end

        def show
          render_success(company: CompanySerializer.detailed(@company))
        end

        def create
          company = Company.create!(company_params)
          render_created(message: "Company created", company: CompanySerializer.detailed(company))
        end

        def update
          @company.update!(company_params)
          render_success(message: "Company updated", company: CompanySerializer.detailed(@company))
        end

        def destroy
          @company.destroy!
          render_success(message: "Company deleted")
        end

        private

        def set_company
          @company = Company.find(params[:id])
        end

        def company_params
          params.require(:company).permit(:name, :legal_name, :registration_number, :tax_id,
            :incorporation_date, :address, :city, :state, :country, :pincode, :phone, :email,
            :website, :logo_url, :is_primary, :status)
        end
      end
    end
  end
end
