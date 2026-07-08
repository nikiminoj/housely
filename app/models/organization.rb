class Organization < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :properties, dependent: :destroy
  has_many :owners, dependent: :destroy

  validates :name, presence: true
  validates :subdomain, presence: true, uniqueness: true, format: { with: /\A[a-z0-9\-]+\z/, message: "only lowercase letters, numbers, and hyphens" }
end
