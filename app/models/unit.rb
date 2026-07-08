class Unit < ApplicationRecord
  belongs_to :property

  enum :status, { vacant: 0, occupied: 1, unavailable: 2 }, prefix: false

  validates :unit_number, presence: true, uniqueness: { scope: :property_id }
  validates :market_rent_cents, numericality: { greater_than_or_equal_to: 0 }

  has_many_attached :photos

  delegate :organization, to: :property
end
