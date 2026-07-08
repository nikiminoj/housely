require 'rails_helper'

RSpec.describe Unit, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:property) }
    it { is_expected.to have_many_attached(:photos) }
  end

  describe 'validations' do
    let(:property) { create(:property) }
    subject { build(:unit, property: property) }

    it { is_expected.to validate_presence_of(:unit_number) }
    it { is_expected.to validate_numericality_of(:market_rent_cents).is_greater_than_or_equal_to(0) }
  end

  describe 'unit_number uniqueness' do
    it 'enforces uniqueness within a property' do
      property = create(:property)
      unit1 = create(:unit, property: property, unit_number: '101')
      unit2 = build(:unit, property: property, unit_number: '101')
      expect(unit2).to be_invalid
    end

    it 'allows same unit_number in different properties' do
      property = create(:property)
      property2 = create(:property)
      unit1 = create(:unit, property: property, unit_number: '101')
      unit2 = create(:unit, property: property2, unit_number: '101')
      expect(unit2).to be_valid
    end
  end

  describe 'enum status' do
    it 'defines status enum with correct values' do
      is_expected.to define_enum_for(:status).with_values(vacant: 0, occupied: 1, unavailable: 2)
    end
  end

  describe '#organization delegation' do
    it 'delegates organization to property' do
      unit = create(:unit)
      expect(unit.organization).to eq(unit.property.organization)
    end
  end

  describe 'factories' do
    it 'creates a valid unit' do
      unit = create(:unit)
      expect(unit).to be_valid
    end

    it 'has a unit_number' do
      unit = create(:unit)
      expect(unit.unit_number).to be_present
    end

    it 'sets default status to vacant' do
      unit = create(:unit)
      expect(unit.status).to eq('vacant')
    end

    it 'sets market_rent_cents' do
      unit = create(:unit)
      expect(unit.market_rent_cents).to eq(150_000)
    end

    it 'creates an occupied unit with :occupied trait' do
      unit = create(:unit, :occupied)
      expect(unit.status).to eq('occupied')
    end

    it 'creates an unavailable unit with :unavailable trait' do
      unit = create(:unit, :unavailable)
      expect(unit.status).to eq('unavailable')
    end

    it 'sets high market rent with :high_rent trait' do
      unit = create(:unit, :high_rent)
      expect(unit.market_rent_cents).to eq(300_000)
    end

    it 'sets low market rent with :low_rent trait' do
      unit = create(:unit, :low_rent)
      expect(unit.market_rent_cents).to eq(75_000)
    end
  end
end
