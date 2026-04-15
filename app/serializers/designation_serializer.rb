class DesignationSerializer
  def self.basic(designation)
    { id: designation.id, name: designation.name, code: designation.code,
      level: designation.level, description: designation.description, status: designation.status }
  end
end
