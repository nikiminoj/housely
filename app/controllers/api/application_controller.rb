class Api::ApplicationController < ActionController::API
    include Pundit::Authorization

    before_action :authenticate_user!
    
    rescue_from Pundit::NotAuthorizedError, with: :forbidden
    rescue_from ActiveRecord::RecordNotFound, with: :not_found

    # Shared pagination/error conventions for all v1 resource controllers.
    DEFAULT_PAGE_SIZE = 25
    private_constant :DEFAULT_PAGE_SIZE

    private

    # Every query starts from the current user's organization —
    # this is the single choke point that prevents cross-tenant leaks.
    def current_organization
        current_user.organization
    end

    def forbidden
        render json: { error: "You are not authorized to perform this action" }, status: :forbidden
    end

    def not_found
        render json: { error: "Not found" }, status: :not_found
    end
      

    def paginate(scope)
        scope.page(params[:page] || 1).per(params[:per_page] || DEFAULT_PAGE_SIZE)
    end
end
