class PublicInventorySharesController < ApplicationController
  allow_unauthenticated_access only: %i[ show analyze create_offer ]

  before_action :set_share_owner, only: %i[ show analyze create_offer ]

  def generate
    regenerated = current_user.public_inventory_share_token.present?
    current_user.regenerate_public_inventory_share_token!

    redirect_to import_export_dashboard_path,
                notice: regenerated ? "Se regeneró tu enlace público. El anterior dejó de funcionar." : "Se generó tu enlace público."
  end

  def show
    @external_inventory_text = ""
    @external_inventory_match = nil
    @external_swap_offer = ExternalSwapOffer.new
  end

  def analyze
    @external_inventory_text = analyze_params[:text]
    @external_inventory_match = preview_for(@external_inventory_text)
    @external_swap_offer = ExternalSwapOffer.new

    render :show, status: @external_inventory_match.success? ? :ok : :unprocessable_content
  end

  def create_offer
    @external_inventory_text = create_offer_params[:text]
    @external_inventory_match = preview_for(@external_inventory_text)
    @external_swap_offer = @share_owner.external_swap_offers.new(
      source_inventory_text: @external_inventory_text,
      status: :pending,
      offered_sticker_ids: [],
      requested_sticker_ids: []
    )
    @external_swap_offer.offered_codes_text = create_offer_params[:offered_codes_text]
    @external_swap_offer.requested_codes_text = create_offer_params[:requested_codes_text]

    unless @external_inventory_match.success?
      @external_swap_offer.errors.add(:base, @external_inventory_match.error_message)
      return render :show, status: :unprocessable_content
    end

    unless @external_swap_offer.valid?
      return render :show, status: :unprocessable_content
    end

    unless selected_stickers_match_available_options?
      @external_swap_offer.errors.add(:base, "La propuesta ya no coincide con el cruce disponible. Vuelve a analizar la lista.")
      return render :show, status: :unprocessable_content
    end

    if @external_swap_offer.save
      redirect_to public_inventory_share_path(@share_owner.public_inventory_share_token),
                  notice: "Tu propuesta se envió."
    else
      render :show, status: :unprocessable_content
    end
  end

  private
    def set_share_owner
      @share_owner = User.find_by!(public_inventory_share_token: params[:token])
    end

    def preview_for(text)
      ExternalInventoryMatchPreview.new(user: @share_owner, text: text).call
    end

    def analyze_params
      params.require(:public_inventory_share).permit(:text)
    end

    def create_offer_params
      params.require(:external_swap_offer).permit(:text, :offered_codes_text, :requested_codes_text)
    end

    def selected_stickers_match_available_options?
      available_offered_ids = @external_inventory_match.can_request.map(&:id)
      available_requested_ids = @external_inventory_match.can_offer.map(&:id)

      (@external_swap_offer.offered_sticker_ids - available_offered_ids).empty? &&
        (@external_swap_offer.requested_sticker_ids - available_requested_ids).empty?
    end
end
