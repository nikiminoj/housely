class Api::V1::PropertiesController < Api::ApplicationController
  before_action :set_property, only: [ :show, :update, :destroy ]

  def index
    properties = policy_scope(current_organization.properties)
    render json: PropertySerializer.new(paginate(properties)).serializable_hash
  end

  def show
    authorize @property
    render json: PropertySerializer.new(@property).serializable_hash
  end

  def create
    property = current_organization.properties.new(property_params)
    authorize property
    property.save!
    render json: PropertySerializer.new(property).serializable_hash, status: :created
  end

  def update
    authorize @property
    @property.update!(property_params)
    render json: PropertySerializer.new(@property).serializable_hash
  end

  def destroy
    authorize @property
    @property.destroy!
    head :no_content
  end

  private

  def set_property
    @property = current_organization.properties.find(params[:id])
  end

  def property_params
    params.require(:property).permit(:name, :address, :city, :state, :zip_code, :property_type, :owner_id)
  end
end
