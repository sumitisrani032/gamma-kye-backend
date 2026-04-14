module Api
  module V1
    class MyProfileController < Api::BaseController
      before_action :set_employee

      def show
        render_success(
          employee: EmployeeSerializer.detailed(@employee),
          personal_detail: @employee.personal_detail ? EmployeePersonalDetailSerializer.basic(@employee.personal_detail) : nil
        )
      end

      def update
        @employee.update!(profile_params)
        render_success(message: "Profile updated", employee: EmployeeSerializer.detailed(@employee))
      end

      def personal_details
        detail = @employee.personal_detail
        return render_success(personal_detail: nil) unless detail

        render_success(personal_detail: EmployeePersonalDetailSerializer.basic(detail))
      end

      def update_personal_details
        detail = @employee.personal_detail || @employee.build_personal_detail(tenant: Current.tenant)
        detail.update!(personal_detail_params)
        render_success(message: "Personal details updated", personal_detail: EmployeePersonalDetailSerializer.basic(detail))
      end

      def bank_details
        details = @employee.bank_details.active
        render_success(bank_details: details.map { |d| EmployeeBankDetailSerializer.basic(d) })
      end

      def documents
        docs = @employee.documents.includes(:attachment)
        render_success(documents: docs.map { |d| EmployeeDocumentSerializer.basic(d) })
      end

      def leave_balances
        year = params.fetch(:year, Date.current.year).to_i
        balances = @employee.leave_balances.includes(:leave_type).for_year(year)
        render_success(leave_balances: balances.map { |b| LeaveBalanceSerializer.basic(b) })
      end

      def attendance_summary
        year = params.fetch(:year, Date.current.year).to_i
        month = params.fetch(:month, Date.current.month).to_i
        summary = AttendanceService.generate_monthly_summary(employee: @employee, year: year, month: month)
        render_success(attendance_summary: AttendanceSummarySerializer.basic(summary))
      end

      private

      def set_employee
        @employee = current_user.employee
        render_error("Employee profile not found", status: :not_found) unless @employee
      end

      def profile_params
        params.require(:employee).permit(:phone, :email_personal, :profile_photo_url)
      end

      def personal_detail_params
        params.require(:personal_detail).permit(
          :current_address, :current_city, :current_state, :current_country, :current_pincode,
          :permanent_address, :permanent_city, :permanent_state, :permanent_country, :permanent_pincode,
          :emergency_contact_name, :emergency_contact_phone, :emergency_contact_relation
        )
      end
    end
  end
end
