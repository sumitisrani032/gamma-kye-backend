class GradeSerializer
  def self.basic(grade)
    { id: grade.id, name: grade.name, code: grade.code, rank: grade.rank,
      description: grade.description, status: grade.status }
  end
end
