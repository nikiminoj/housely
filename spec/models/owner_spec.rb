require 'rails_helper'

RSpec.describe Owner, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:organization) }
    it { is_expected.to belong_to(:user).optional }
    it { is_expected.to have_many(:properties).dependent(:nullify) }
  end

  describe 'validations' do
    subject { build(:owner) }

    it { is_expected.to validate_presence_of(:name) }
  end

  describe 'factories' do
    it 'creates a valid owner' do
      owner = create(:owner)
      expect(owner).to be_valid
    end

    it 'has a name' do
      owner = create(:owner)
      expect(owner.name).to be_present
    end

    it 'belongs to an organization' do
      owner = create(:owner)
      expect(owner.organization).to be_present
    end

    it 'associates a user with :with_user trait' do
      owner = create(:owner, :with_user)
      expect(owner.user).to be_present
    end

    it 'associates user to same organization' do
      owner = create(:owner, :with_user)
      expect(owner.user.organization).to eq(owner.organization)
    end

    it 'creates 2 properties with :with_properties trait' do
      owner = create(:owner, :with_properties)
      expect(owner.properties.count).to eq(2)
    end

    it 'associates properties to the owner' do
      owner = create(:owner, :with_properties)
      owner.properties.each do |property|
        expect(property.owner).to eq(owner)
      end
    end
  end
end
