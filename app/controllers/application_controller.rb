class ApplicationController < ActionController::Base
  include Pundit::Authorization
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
    
    
  rescue_from Pundit::NotAuthorizedError, with: :forbidden
  rescue_from ActiveRecord::RecordNotFound, with: :not_found

  private

  # Every query starts from the current user's organization —
  # this is the single choke point that prevents cross-tenant leaks.
  def current_organization
      current_user.organization
  end

  def forbidden
    respond_to do |format|
      format.html { redirect_to root_path, alert: "You are not authorized to perform this action" }
      format.json { render json: { error: "You are not authorized to perform this action" }, status: :forbidden }
    end
  end

  def not_found
    respond_to do |format|
      format.html { redirect_to root_path, alert: "The requested resource was not found" }
      format.json { render json: { error: "Not found" }, status: :not_found }
    end
  end
end
