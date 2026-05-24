class ExternalSwapOffersController < ApplicationController
  def accept
    offer = current_user.external_swap_offers.find(params[:id])
    offer.accept!
    redirect_to swap_offers_path,
                notice: "La propuesta pública fue aceptada y tu inventario se actualizó."
  rescue ExternalSwapOfferAcceptance::InvalidState => error
    redirect_to swap_offers_path, alert: error.message
  end

  def decline
    offer = current_user.external_swap_offers.find(params[:id])
    offer.decline!
    redirect_to swap_offers_path,
                notice: "La propuesta pública fue rechazada."
  rescue ExternalSwapOfferAcceptance::InvalidState => error
    redirect_to swap_offers_path, alert: error.message
  end
end
