class UserSerializer
  include JSONAPI::Serializer
  attributes :email_address, :first_name, :last_name, :role, :organization_id
end
