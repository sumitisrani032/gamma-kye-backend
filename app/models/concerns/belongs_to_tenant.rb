module BelongsToTenant
  extend ActiveSupport::Concern

  included do
    belongs_to :tenant

    validates :tenant_id, presence: true

    default_scope -> { where(tenant_id: Current.tenant&.id) if Current.tenant }

    before_validation :set_tenant, on: :create
  end

  private

  def set_tenant
    self.tenant_id ||= Current.tenant&.id
  end
end
