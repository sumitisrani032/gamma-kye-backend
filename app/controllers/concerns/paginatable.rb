module Paginatable
  extend ActiveSupport::Concern

  DEFAULT_PER_PAGE = 25
  MAX_PER_PAGE = 100

  # Applies page/per_page to a relation and returns the paginated results
  # plus a meta block for the response body.
  #
  # Usage:
  #   records, meta = paginate(Employee.all.order(:created_at))
  #   render_success(employees: records.map { ... }, pagination: meta)
  def paginate(relation)
    page     = [ params[:page].to_i, 1 ].max
    per_page = pagination_per_page

    offset = (page - 1) * per_page
    total  = relation.respond_to?(:except) ? relation.except(:order, :limit, :offset).count : relation.count

    paginated = relation.limit(per_page).offset(offset)

    meta = {
      page: page,
      per_page: per_page,
      total: total,
      total_pages: (total.to_f / per_page).ceil
    }

    [ paginated, meta ]
  end

  private

  def pagination_per_page
    requested = params[:per_page].to_i
    return DEFAULT_PER_PAGE if requested <= 0
    [ requested, MAX_PER_PAGE ].min
  end
end
