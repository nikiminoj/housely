class Owner < ApplicationRecord
  belongs_to :organization
  belongs_to :user, optional: true

  has_many :properties, dependent: :nullify

  validates :name, presence: true
end
