require 'rails_helper'

RSpec.describe Admin, type: :model do
  describe 'devise modules' do
    it 'includes database_authenticatable' do
      expect(Admin.devise_modules).to include(:database_authenticatable)
    end

    it 'includes recoverable' do
      expect(Admin.devise_modules).to include(:recoverable)
    end

    it 'includes registerable' do
      expect(Admin.devise_modules).to include(:registerable)
    end

    it 'includes rememberable' do
      expect(Admin.devise_modules).to include(:rememberable)
    end

    it 'includes validatable' do
      expect(Admin.devise_modules).to include(:validatable)
    end
  end

  describe 'factories' do
    it 'creates a valid admin' do
      admin = create(:admin)
      expect(admin).to be_valid
    end

    it 'has a unique email' do
      create(:admin, email: 'test@example.com')
      expect(build(:admin, email: 'test@example.com')).to be_invalid
    end

    it 'has a password' do
      admin = create(:admin)
      expect(admin.encrypted_password).to be_present
    end

    it 'can authenticate with password' do
      password = 'TestPassword123!'
      admin = create(:admin, password: password, password_confirmation: password)
      expect(admin.valid_password?(password)).to be true
      expect(admin.valid_password?('WrongPassword')).to be false
    end
  end
end
