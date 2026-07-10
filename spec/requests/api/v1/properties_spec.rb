require 'rails_helper'

RSpec.describe "Api::V1::Properties", type: :request do
  let(:organization) { create(:organization) }
  let(:user) { create(:user, organization: organization, role: :manager) }
  let(:headers) do
    # Generate a JWT token for the user
    token = user.generate_jwt
    { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
  end

  describe "GET /api/v1/properties" do
    context "when user is authenticated" do
      let!(:properties) { create_list(:property, 5, organization: organization) }
      let!(:other_properties) { create_list(:property, 3) }

      it "returns all properties for the user's organization" do
        get "/api/v1/properties", headers: headers
        expect(response).to have_http_status(:ok)
      end

      it "returns only properties from user's organization" do
        get "/api/v1/properties", headers: headers
        body = JSON.parse(response.body)
        
        # The response includes pagination and data
        returned_ids = body['data'].map { |p| p['id'].to_i }
        organization_ids = properties.map(&:id)
        
        expect(returned_ids).to match_array(organization_ids)
      end

      it "does not return properties from other organizations" do
        get "/api/v1/properties", headers: headers
        body = JSON.parse(response.body)
        
        returned_ids = body['data'].map { |p| p['id'].to_i }
        other_ids = other_properties.map(&:id)
        
        other_ids.each do |id|
          expect(returned_ids).not_to include(id)
        end
      end

      it "supports pagination" do
        create_list(:property, 30, organization: organization)
        
        get "/api/v1/properties?page=1&per_page=10", headers: headers
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['data'].length).to be <= 10
      end

      it "returns property with correct attributes" do
        property = properties.first
        get "/api/v1/properties", headers: headers
        body = JSON.parse(response.body)
        
        returned_property = body['data'].find { |p| p['id'].to_i == property.id }
        expect(returned_property['attributes']['name']).to eq(property.name)
        expect(returned_property['attributes']['address']).to eq(property.address)
        expect(returned_property['attributes']['city']).to eq(property.city)
        expect(returned_property['attributes']['state']).to eq(property.state)
        expect(returned_property['attributes']['zip']).to eq(property.zip)
        expect(returned_property['attributes']['property_type']).to eq(property.property_type)
      end
    end

    context "when user is not authenticated" do
      it "returns 401 unauthorized" do
        get "/api/v1/properties"
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET /api/v1/properties/:id" do
    let(:property) { create(:property, organization: organization) }

    context "when user is authenticated and authorized" do
      it "returns the property" do
        get "/api/v1/properties/#{property.id}", headers: headers
        expect(response).to have_http_status(:ok)
      end

      it "returns property with correct attributes" do
        get "/api/v1/properties/#{property.id}", headers: headers
        body = JSON.parse(response.body)
        
        expect(body['data']['attributes']['name']).to eq(property.name)
        expect(body['data']['attributes']['address']).to eq(property.address)
        expect(body['data']['attributes']['property_type']).to eq(property.property_type)
      end
    end

    context "when property belongs to different organization" do
      let(:other_organization) { create(:organization) }
      let(:other_property) { create(:property, organization: other_organization) }

      it "returns 404 not found" do
        get "/api/v1/properties/#{other_property.id}", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when property does not exist" do
      it "returns 404 not found" do
        get "/api/v1/properties/99999", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when user is not authenticated" do
      it "returns 401 unauthorized" do
        get "/api/v1/properties/#{property.id}"
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "POST /api/v1/properties" do
    let(:valid_params) do
      {
        property: {
          name: "New Property",
          address: "123 Main St",
          city: "New York",
          state: "NY",
          zip_code: "10001",
          property_type: "residential"
        }
      }
    end

    let(:invalid_params) do
      {
        property: {
          name: "Incomplete Property"
          # Missing required fields
        }
      }
    end

    context "when user is authenticated and authorized" do
      it "creates a new property" do
        expect {
          post "/api/v1/properties", params: valid_params, headers: headers
        }.to change(Property, :count).by(1)
      end

      it "returns 201 created status" do
        post "/api/v1/properties", params: valid_params, headers: headers
        expect(response).to have_http_status(:created)
      end

      it "returns the created property" do
        post "/api/v1/properties", params: valid_params, headers: headers
        body = JSON.parse(response.body)
        
        expect(body['data']['attributes']['name']).to eq("New Property")
        expect(body['data']['attributes']['address']).to eq("123 Main St")
        expect(body['data']['attributes']['city']).to eq("New York")
      end

      it "associates property with user's organization" do
        post "/api/v1/properties", params: valid_params, headers: headers
        created_property = Property.last
        
        expect(created_property.organization).to eq(organization)
      end

      it "handles invalid parameters" do
        post "/api/v1/properties", params: invalid_params, headers: headers
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "when user without permission attempts to create" do
      let(:unauthorized_user) { create(:user, organization: organization, role: :tenant) }
      let(:unauthorized_headers) do
        token = unauthorized_user.generate_jwt
        { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
      end

      it "returns 403 forbidden" do
        post "/api/v1/properties", params: valid_params, headers: unauthorized_headers
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when user is not authenticated" do
      it "returns 401 unauthorized" do
        post "/api/v1/properties", params: valid_params
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "PUT /api/v1/properties/:id" do
    let(:property) { create(:property, organization: organization) }
    let(:update_params) do
      {
        property: {
          name: "Updated Property Name",
          address: "456 Oak Ave"
        }
      }
    end

    context "when user is authenticated and authorized" do
      it "updates the property" do
        put "/api/v1/properties/#{property.id}", params: update_params, headers: headers
        property.reload
        
        expect(property.name).to eq("Updated Property Name")
        expect(property.address).to eq("456 Oak Ave")
      end

      it "returns 200 ok status" do
        put "/api/v1/properties/#{property.id}", params: update_params, headers: headers
        expect(response).to have_http_status(:ok)
      end

      it "returns the updated property" do
        put "/api/v1/properties/#{property.id}", params: update_params, headers: headers
        body = JSON.parse(response.body)
        
        expect(body['data']['attributes']['name']).to eq("Updated Property Name")
        expect(body['data']['attributes']['address']).to eq("456 Oak Ave")
      end

      it "preserves other attributes" do
        original_city = property.city
        put "/api/v1/properties/#{property.id}", params: update_params, headers: headers
        property.reload
        
        expect(property.city).to eq(original_city)
      end
    end

    context "when property belongs to different organization" do
      let(:other_organization) { create(:organization) }
      let(:other_property) { create(:property, organization: other_organization) }

      it "returns 404 not found" do
        put "/api/v1/properties/#{other_property.id}", params: update_params, headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when user without permission attempts to update" do
      let(:unauthorized_user) { create(:user, organization: organization, role: :tenant) }
      let(:unauthorized_headers) do
        token = unauthorized_user.generate_jwt
        { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
      end

      it "returns 403 forbidden" do
        put "/api/v1/properties/#{property.id}", params: update_params, headers: unauthorized_headers
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when user is not authenticated" do
      it "returns 401 unauthorized" do
        put "/api/v1/properties/#{property.id}", params: update_params
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "DELETE /api/v1/properties/:id" do
    let!(:property) { create(:property, organization: organization) }

    context "when user is authenticated and authorized" do
      it "deletes the property" do
        expect {
          delete "/api/v1/properties/#{property.id}", headers: headers
        }.to change(Property, :count).by(-1)
      end

      it "returns 204 no content status" do
        delete "/api/v1/properties/#{property.id}", headers: headers
        expect(response).to have_http_status(:no_content)
      end

      it "property is no longer accessible" do
        delete "/api/v1/properties/#{property.id}", headers: headers
        
        expect {
          Property.find(property.id)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end

    context "when property belongs to different organization" do
      let(:other_organization) { create(:organization) }
      let(:other_property) { create(:property, organization: other_organization) }

      it "returns 404 not found" do
        delete "/api/v1/properties/#{other_property.id}", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when user without permission attempts to delete" do
      let(:unauthorized_user) { create(:user, organization: organization, role: :tenant) }
      let(:unauthorized_headers) do
        token = unauthorized_user.generate_jwt
        { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
      end

      it "returns 403 forbidden" do
        delete "/api/v1/properties/#{property.id}", headers: unauthorized_headers
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when user is not authenticated" do
      it "returns 401 unauthorized" do
        delete "/api/v1/properties/#{property.id}"
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "API Response Format" do
    let(:property) { create(:property, organization: organization) }

    it "returns JSON serialized response" do
      get "/api/v1/properties/#{property.id}", headers: headers
      
      expect(response.content_type).to match(a_string_including("application/json"))
    end

    it "includes correct JSON API structure for single resource" do
      get "/api/v1/properties/#{property.id}", headers: headers
      body = JSON.parse(response.body)
      
      expect(body).to have_key('data')
      expect(body['data']).to have_key('id')
      expect(body['data']).to have_key('type')
      expect(body['data']).to have_key('attributes')
    end

    it "includes correct JSON API structure for collection" do
      create(:property, organization: organization)
      get "/api/v1/properties", headers: headers
      body = JSON.parse(response.body)
      
      expect(body).to have_key('data')
      expect(body['data']).to be_an(Array)
    end
  end
end
