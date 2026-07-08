require 'rails_helper'

RSpec.describe Property, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:organization) }
    it { is_expected.to belong_to(:owner).optional }
    it { is_expected.to have_many(:units).dependent(:destroy) }
    it { is_expected.to have_many_attached(:photos) }
  end

  describe 'validations' do
    subject { build(:property) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:address) }
    it { is_expected.to validate_presence_of(:city) }
    it { is_expected.to validate_presence_of(:state) }
    it { is_expected.to validate_presence_of(:zip) }
  end

  describe 'enum property_type' do
    it 'defines property_type enum with correct values' do
      is_expected.to define_enum_for(:property_type).with_values(residential: 0, commercial: 1, mixed: 2)
    end
  end

  describe 'factories' do
    it 'builds a valid property' do
      property = build(:property)
      expect(property).to be_valid
    end

    it 'creates a property with default type residential' do
      property = create(:property)
      expect(property.property_type).to eq('residential')
    end

    it 'creates a property with address details' do
      property = create(:property)
      expect(property.address).to be_present
      expect(property.city).to be_present
      expect(property.state).to be_present
      expect(property.zip).to be_present
    end

    it 'creates a commercial property with :commercial trait' do
      property = create(:property, :commercial)
      expect(property.property_type).to eq('commercial')
    end

    it 'creates a mixed property with :mixed trait' do
      property = create(:property, :mixed)
      expect(property.property_type).to eq('mixed')
    end

    it 'associates an owner with :with_owner trait' do
      property = create(:property, :with_owner)
      expect(property.owner).to be_present
    end

    it 'associates owner to same organization' do
      property = create(:property, :with_owner)
      expect(property.owner.organization).to eq(property.organization)
    end

    it 'creates 3 units with :with_units trait' do
      property = create(:property, :with_units)
      expect(property.units.count).to eq(3)
    end

    it 'associates units to the property' do
      property = create(:property, :with_units)
      property.units.each do |unit|
        expect(unit.property).to eq(property)
      end
    end
  end
end
