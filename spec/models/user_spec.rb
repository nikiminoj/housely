require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:organization) }
    it { is_expected.to have_one(:owner_profile).class_name('Owner').dependent(:nullify) }
    it { is_expected.to have_many(:leases).dependent(:restrict_with_error) }
  end

  describe 'validations' do
    subject { build(:user) }

    it { is_expected.to validate_presence_of(:first_name) }
    it { is_expected.to validate_presence_of(:last_name) }
  end

  describe 'devise modules' do
    it 'includes database_authenticatable' do
      expect(User.devise_modules).to include(:database_authenticatable)
    end

    it 'includes jwt_authenticatable' do
      expect(User.devise_modules).to include(:jwt_authenticatable)
    end

    it 'includes confirmable' do
      expect(User.devise_modules).to include(:confirmable)
    end
  end

  describe '#full_name' do
    it 'returns concatenated first and last name' do
      user = build(:user, first_name: 'John', last_name: 'Doe')
      expect(user.full_name).to eq('John Doe')
    end
  end

  describe 'enum role' do
    it 'defines role enum with correct values' do
      is_expected.to define_enum_for(:role).with_values(admin: 0, manager: 1, owner: 2, tenant: 3, vendor: 4)
    end
  end

  describe 'factories' do
    it 'builds a valid user with :user trait' do
      user = build(:user)
      expect(user).to be_valid
    end

    it 'creates a user with default role tenant' do
      user = create(:user)
      expect(user.role).to eq('tenant')
    end

    it 'creates a confirmed user' do
      user = create(:user)
      expect(user.confirmed_at).to be_present
    end

    it 'creates a user with :admin trait' do
      user = create(:user, :admin)
      expect(user.role).to eq('admin')
    end

    it 'creates a user with :manager trait' do
      user = create(:user, :manager)
      expect(user.role).to eq('manager')
    end

    it 'creates a user with :owner trait' do
      user = create(:user, :owner)
      expect(user.role).to eq('owner')
    end

    it 'creates a user with :vendor trait' do
      user = create(:user, :vendor)
      expect(user.role).to eq('vendor')
    end

    it 'creates an unconfirmed user with :unconfirmed trait' do
      user = create(:user, :unconfirmed)
      expect(user.confirmed_at).to be_nil
    end

    it 'creates an owner profile with :with_owner_profile trait' do
      user = create(:user, :with_owner_profile)
      expect(user.owner_profile).to be_present
    end

    it 'associates owner to same organization' do
      user = create(:user, :with_owner_profile)
      expect(user.owner_profile.organization).to eq(user.organization)
    end
  end
end
