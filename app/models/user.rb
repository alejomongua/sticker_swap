class User < ApplicationRecord
  belongs_to :active_group, class_name: "Group", optional: true
  has_many :admin_groups,
           class_name: "Group",
           foreign_key: :admin_user_id,
           inverse_of: :admin_user
  has_many :group_memberships, dependent: :destroy
  has_many :groups, through: :group_memberships
  has_secure_password
  has_many :inventory_items, dependent: :destroy
  has_many :external_swap_offers, dependent: :destroy
  has_many :received_swap_offers,
           class_name: "SwapOffer",
           foreign_key: :receiver_id,
           inverse_of: :receiver,
           dependent: :destroy
  has_many :sent_swap_offers,
           class_name: "SwapOffer",
           foreign_key: :sender_id,
           inverse_of: :sender,
           dependent: :destroy
  has_many :sessions, dependent: :destroy

  normalizes :email, with: ->(value) { value.to_s.strip.downcase }
  normalizes :username, with: ->(value) { value.to_s.strip }

  before_validation :default_offer_notifications_on_create, on: :create

  validates :email,
            format: { with: URI::MailTo::EMAIL_REGEXP, message: "no es válido" },
            presence: true,
            uniqueness: true
  validates :password, length: { minimum: 8, message: "debe tener al menos 8 caracteres" }, if: -> { password.present? }
  validates :public_inventory_share_token, uniqueness: true, allow_nil: true
  validates :username, length: { maximum: 30 }, presence: true, uniqueness: { case_sensitive: false }
  validate :active_group_must_belong_to_user

  def duplicate_items
    inventory_items.duplicate.includes(:sticker).ordered
  end

  def missing_items
    inventory_items.missing.includes(:sticker).ordered
  end

  def duplicate_codes_text
    inventory_codes_text(duplicate_items, repeat_by_quantity: true)
  end

  def missing_codes_text
    inventory_codes_text(missing_items)
  end

  def password_reset_token
    signed_id(expires_in: 30.minutes, purpose: :password_reset)
  end

  def regenerate_public_inventory_share_token!
    update!(public_inventory_share_token: self.class.generate_unique_public_inventory_share_token)
  end

  def self.find_by_password_reset_token!(token)
    find_signed!(token, purpose: :password_reset)
  end

  def receive_offer_notifications=(value)
    @receive_offer_notifications_explicitly_set = true
    super
  end

  def admin_of?(group)
    admin_groups.exists?(id: group.id)
  end

  def member_of?(group)
    groups.exists?(id: group.id)
  end

  def sync_active_group!
    next_group_id = if active_group_id.present? && group_memberships.exists?(group_id: active_group_id)
      active_group_id
    else
      group_memberships.order(:created_at, :id).pick(:group_id)
    end

    update_column(:active_group_id, next_group_id)
  end

  private
    def inventory_codes_text(items, repeat_by_quantity: false)
      items.flat_map do |inventory_item|
        occurrences = repeat_by_quantity ? inventory_item.quantity : 1
        Array.new(occurrences, inventory_item.code)
      end.join(", ")
    end

    def active_group_must_belong_to_user
      return if active_group_id.blank? || group_memberships.exists?(group_id: active_group_id)

      errors.add(:active_group, "debe ser uno de tus grupos")
    end

    def default_offer_notifications_on_create
      return if @receive_offer_notifications_explicitly_set

      self[:receive_offer_notifications] = false
    end

    def self.generate_unique_public_inventory_share_token
      loop do
        token = SecureRandom.urlsafe_base64(18)
        break token unless exists?(public_inventory_share_token: token)
      end
    end
end
