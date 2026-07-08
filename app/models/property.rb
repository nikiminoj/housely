class Property < ApplicationRecord
  belongs_to :organization
  belongs_to :owner, optional: true

  has_many :units, dependent: :destroy

  enum :property_type, { residential: 0, commercial: 1, mixed: 2 }, prefix: false

  validates :name, :address, :city, :state, :zip, presence: true

  has_many_attached :photos
end
