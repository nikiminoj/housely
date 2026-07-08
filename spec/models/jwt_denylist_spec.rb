require 'rails_helper'

RSpec.describe JwtDenylist, type: :model do
  describe 'revocation strategy' do
    it 'includes Devise::JWT::RevocationStrategies::Denylist' do
      expect(JwtDenylist.included_modules).to include(Devise::JWT::RevocationStrategies::Denylist)
    end
  end

  describe 'table name' do
    it 'uses jwt_denylists table' do
      expect(JwtDenylist.table_name).to eq('jwt_denylists')
    end
  end

  describe 'factories' do
    it 'creates a valid JWT denylist entry' do
      jwt_token = create(:jwt_denylist)
      expect(jwt_token).to be_valid
    end

    it 'has a jti token' do
      jwt_token = create(:jwt_denylist)
      expect(jwt_token.jti).to be_present
    end

    it 'generates unique tokens' do
      token1 = create(:jwt_denylist)
      token2 = create(:jwt_denylist)
      expect(token1.jti).not_to eq(token2.jti)
    end
  end
end
