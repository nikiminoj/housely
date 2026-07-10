class User < ApplicationRecord
  rolify
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  # devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :confirmable, :trackable, :validatable, :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  belongs_to :organization

  enum :role, { admin: 0, manager: 1, owner: 2, tenant: 3, vendor: 4 }, prefix: false

  has_one :owner_profile, class_name: "Owner", dependent: :nullify
  has_many :leases, dependent: :restrict_with_error # tenant's leases (added in leasing phase)

  validates :first_name, :last_name, presence: true

  def full_name
    "#{first_name} #{last_name}"
  end

  def generate_jwt
    Warden::JWTAuth::UserEncoder.new.call(self, :user, nil).first
  end
end
