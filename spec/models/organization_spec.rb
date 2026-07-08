require 'rails_helper'

RSpec.describe Organization, type: :model do
  describe 'associations' do
    it { is_expected.to have_many(:users).dependent(:destroy) }
    it { is_expected.to have_many(:properties).dependent(:destroy) }
    it { is_expected.to have_many(:owners).dependent(:destroy) }
  end

  describe 'validations' do
    subject { build(:organization) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:subdomain) }
    it { is_expected.to validate_uniqueness_of(:subdomain) }
  end

  describe 'subdomain format validation' do
    it 'accepts valid subdomain with lowercase letters' do
      org = build(:organization, subdomain: 'myorg')
      expect(org).to be_valid
    end

    it 'accepts valid subdomain with numbers' do
      org = build(:organization, subdomain: 'org123')
      expect(org).to be_valid
    end

    it 'accepts valid subdomain with hyphens' do
      org = build(:organization, subdomain: 'my-org')
      expect(org).to be_valid
    end

    it 'rejects uppercase letters' do
      org = build(:organization, subdomain: 'MyOrg')
      expect(org).to be_invalid
    end

    it 'rejects special characters' do
      org = build(:organization, subdomain: 'my_org')
      expect(org).to be_invalid
    end

    it 'rejects spaces' do
      org = build(:organization, subdomain: 'my org')
      expect(org).to be_invalid
    end
  end

  describe 'factories' do
    it 'creates a valid organization' do
      organization = create(:organization)
      expect(organization).to be_valid
    end

    it 'has a name' do
      organization = create(:organization)
      expect(organization.name).to be_present
    end

    it 'has a subdomain' do
      organization = create(:organization)
      expect(organization.subdomain).to be_present
    end

    it 'generates unique subdomains' do
      org1 = create(:organization)
      org2 = create(:organization)
      expect(org1.subdomain).not_to eq(org2.subdomain)
    end
  end
end
