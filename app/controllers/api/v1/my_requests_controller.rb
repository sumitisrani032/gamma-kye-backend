module Api
  module V1
    class MyRequestsController < Api::BaseController
      # Returns all requests (leave, WFH, attendance regularization) submitted by
      # the current employee, normalized to a common shape. Supports filtering by
      # status, type, and date range, plus pagination.
      #
      # Filters:
      #   ?status=pending|approved|rejected|cancelled
      #   ?type=leave_request|wfh_request|attendance_regularization
      #     (can be repeated to include multiple types: ?type[]=leave_request&type[]=wfh_request)
      #   ?from=YYYY-MM-DD  (inclusive)
      #   ?to=YYYY-MM-DD    (inclusive)
      def index
        employee = current_user.employee
        return render_error("Employee profile not found", status: :not_found) unless employee

        rows = MyRequestsService.fetch(
          employee: employee,
          status: params[:status],
          type: params[:type],
          from: parse_date(params[:from]),
          to: parse_date(params[:to])
        )

        paginated, meta = paginate_array(rows)

        render_success(
          my_requests: paginated,
          pagination: meta,
          summary: summarize(rows)
        )
      end

      private

      def parse_date(value)
        return nil if value.blank?
        Date.parse(value.to_s)
      rescue ArgumentError
        nil
      end

      # In-memory pagination — rows are already sorted by the service.
      def paginate_array(rows)
        page     = [ params[:page].to_i, 1 ].max
        per_page = [ (params[:per_page].to_i.positive? ? params[:per_page].to_i : 25), 100 ].min
        offset   = (page - 1) * per_page
        total    = rows.size

        [
          rows[offset, per_page] || [],
          { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil }
        ]
      end

      def summarize(rows)
        {
          total: rows.size,
          by_status: rows.group_by { |r| r[:status] }.transform_values(&:count),
          by_type: rows.group_by { |r| r[:type] }.transform_values(&:count)
        }
      end
    end
  end
end
