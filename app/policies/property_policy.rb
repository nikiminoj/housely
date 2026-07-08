class PropertyPolicy < ApplicationPolicy
  def show?
    same_organization? && (user.admin? || user.manager? || owns_property)
  end

  def update?
    show? && (user.admin? || user.manager?)
  end

  def destroy?
    same_organization? && (user.admin?)
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      case
      when user.admin?, user.manager?
        scope.all
      when user.owner?
        scope.where(owner: user.owner_profile)
      else
        scope.none
      end
    end
  end

  private
  def owns_property?
    user.owner? && record.owner == user.owner_profile
  end
end
