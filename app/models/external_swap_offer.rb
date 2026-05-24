class ExternalSwapOffer < ApplicationRecord
  PRESENTIAL_LABEL = "Propuesta presencial".freeze

  belongs_to :user

  enum :status, { pending: 0, accepted: 1, declined: 2 }

  attr_writer :offered_codes_text, :requested_codes_text

  before_validation :assign_sender_defaults
  before_validation :resolve_sticker_codes_inputs
  before_validation :normalize_sticker_ids

  validates :status, presence: true
  validate :sticker_lists_must_be_present
  validate :sticker_lists_must_not_overlap
  validate :parsed_codes_must_exist
  validate :inventory_must_match, on: :create
  validate :no_duplicate_pending_offer, on: :create

  scope :latest_first, -> { order(created_at: :desc) }

  def accept!
    ExternalSwapOfferAcceptance.new(self).call
  end

  def decline!
    raise ExternalSwapOfferAcceptance::InvalidState, "La propuesta ya fue respondida." unless pending?

    update!(status: :declined, responded_at: Time.current)
  end

  def offered_stickers
    stickers_for_ids(offered_sticker_ids)
  end

  def requested_stickers
    stickers_for_ids(requested_sticker_ids)
  end

  def offered_codes_text
    return @offered_codes_text if instance_variable_defined?(:@offered_codes_text)

    sticker_codes_text(offered_sticker_ids)
  end

  def requested_codes_text
    return @requested_codes_text if instance_variable_defined?(:@requested_codes_text)

    sticker_codes_text(requested_sticker_ids)
  end

  def status_label
    case status
    when "accepted" then "Aceptada"
    when "declined" then "Rechazada"
    else "Pendiente"
    end
  end

  def sender_label
    PRESENTIAL_LABEL
  end

  private
    def assign_sender_defaults
      self.sender_name = PRESENTIAL_LABEL
      self.sender_contact = ""
    end

    def resolve_sticker_codes_inputs
      resolve_codes_input(:offered) if instance_variable_defined?(:@offered_codes_text)
      resolve_codes_input(:requested) if instance_variable_defined?(:@requested_codes_text)
    end

    def normalize_sticker_ids
      self.offered_sticker_ids = normalize_ids(offered_sticker_ids)
      self.requested_sticker_ids = normalize_ids(requested_sticker_ids)
    end

    def sticker_lists_must_be_present
      errors.add(:base, "Debes elegir al menos una figura para ofrecer.") if offered_sticker_ids.blank?
      errors.add(:base, "Debes elegir al menos una figura para solicitar.") if requested_sticker_ids.blank?
    end

    def sticker_lists_must_not_overlap
      return if (offered_sticker_ids & requested_sticker_ids).empty?

      errors.add(:base, "No puedes ofrecer y solicitar la misma figura en un mismo intercambio.")
    end

    def parsed_codes_must_exist
      errors.add(:base, "No encontramos estas figuras para ofrecer: #{formatted_codes(@invalid_offered_codes)}.") if @invalid_offered_codes.present?
      errors.add(:base, "No encontramos estas figuras para solicitar: #{formatted_codes(@invalid_requested_codes)}.") if @invalid_requested_codes.present?
    end

    def inventory_must_match
      return if user.blank? || offered_sticker_ids.blank? || requested_sticker_ids.blank?

      validate_inventory_side(
        sticker_ids: offered_sticker_ids,
        status: :missing,
        message: "Esta persona ya no necesita estas figuras"
      )
      validate_inventory_side(
        sticker_ids: requested_sticker_ids,
        status: :duplicate,
        message: "Esta persona ya no tiene estas figuras disponibles"
      )
    end

    def no_duplicate_pending_offer
      return if user_id.blank? || offered_sticker_ids.blank? || requested_sticker_ids.blank?

      duplicate_offer = self.class.pending.where(
        user_id: user_id,
        offered_sticker_ids: offered_sticker_ids,
        requested_sticker_ids: requested_sticker_ids
      )
      duplicate_offer = duplicate_offer.where.not(id: id) if persisted?

      errors.add(:base, "Ya existe una propuesta pendiente idéntica.") if duplicate_offer.exists?
    end

    def validate_inventory_side(sticker_ids:, status:, message:)
      unavailable_ids = sticker_ids.reject do |sticker_id|
        user.inventory_items.exists?(sticker_id: sticker_id, status: status)
      end
      return if unavailable_ids.empty?

      errors.add(:base, "#{message}: #{sticker_summary(unavailable_ids)}.")
    end

    def resolve_codes_input(side)
      raw_text = instance_variable_get("@#{side}_codes_text")
      parsed_codes = parse_codes_list(raw_text)
      invalid_codes = []
      sticker_ids = parsed_codes.filter_map do |code|
        sticker = Sticker.find_by_code(code)

        if sticker
          sticker.id
        else
          invalid_codes << code
          nil
        end
      end

      instance_variable_set("@invalid_#{side}_codes", invalid_codes.uniq)
      public_send("#{side}_sticker_ids=", sticker_ids)
    end

    def normalize_ids(ids)
      Array(ids).filter_map do |value|
        Integer(value, exception: false)
      end.uniq
    end

    def parse_codes_list(raw_text)
      raw_text.to_s.split(/[^A-Za-z0-9]+/).filter_map do |token|
        normalized = token.to_s.upcase.strip
        normalized.presence
      end
    end

    def stickers_for_ids(ids)
      stickers_by_id = Sticker.where(id: ids).index_by(&:id)
      ids.filter_map { |sticker_id| stickers_by_id[sticker_id] }
    end

    def sticker_codes_text(ids)
      stickers_for_ids(ids).map(&:code).join(", ")
    end

    def sticker_summary(ids)
      stickers_for_ids(ids).map(&:display_name).join(", ")
    end

    def formatted_codes(codes)
      Array(codes).join(", ")
    end
end
