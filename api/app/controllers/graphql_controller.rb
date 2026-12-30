class GraphqlController < ApplicationController
  def execute
    require_csrf!
    require_session!
    result = CtfArisksecSchema.execute(params[:query], variables: ensure_hash(params[:variables]), context: { current_user: current_user, current_session: current_web_session })
    render json: result
  rescue ActionController::BadRequest, ApplicationController::Unauthorized, ActionController::InvalidAuthenticityToken => e
    status = e.is_a?(ApplicationController::Unauthorized) ? :unauthorized : :forbidden
    render json: { error: e.message }, status: status
  end

  private

  def ensure_hash(value)
    case value
    when ActionController::Parameters then value.to_unsafe_h
    when Hash then value
    else {}
    end
  end
end
