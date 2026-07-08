require 'rails_helper'

RSpec.describe Role, type: :model do
  describe 'associations' do
    it { is_expected.to have_and_belong_to_many(:users) }
    it { is_expected.to belong_to(:resource).optional.with_foreign_key(nil) }
  end

  describe 'validations' do
    subject { build(:role) }

    it { is_expected.to validate_inclusion_of(:resource_type).in_array(Rolify.resource_types).allow_nil }
  end

  describe 'factories' do
    it 'creates a valid role' do
      role = create(:role)
      expect(role).to be_valid
    end

    it 'has a name' do
      role = create(:role)
      expect(role.name).to be_present
    end

    it 'generates unique names' do
      role1 = create(:role, name: 'unique_role')
      role2 = create(:role)
      expect(role1.name).not_to eq(role2.name)
    end
  end
end
