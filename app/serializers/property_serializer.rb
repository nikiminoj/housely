class PropertySerializer
  include JSONAPI::Serializer
  attributes :name, :address, :city, :state, :zip, :property_type, :created_at

  belongs_to :owner
  has_many :units
end
