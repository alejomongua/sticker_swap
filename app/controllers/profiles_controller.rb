class ProfilesController < ApplicationController
  before_action :set_user

  def edit
  end

  def update
    attributes = profile_params
    password_changed = attributes[:password].present?

    unless password_changed
      attributes = attributes.except(:password, :password_confirmation)
    end

    if password_changed && !@user.authenticate(params.dig(:user, :current_password))
      @user.assign_attributes(attributes.except(:password, :password_confirmation))
      @user.errors.add(:current_password, "no coincide con tu contraseña actual")
      render :edit, status: :unprocessable_content
      return
    end

    if @user.update(attributes)
      @user.sessions.where.not(id: Current.session.id).destroy_all if password_changed
      redirect_to edit_profile_path, notice: "Tu perfil se actualizó correctamente."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy_missing_inventory
    deleted_count = @user.inventory_items.missing.delete_all
    redirect_to edit_profile_path,
                notice: deleted_count.positive? ? "Se borraron todos tus faltantes." : "No había faltantes para borrar.",
                status: :see_other
  end

  def destroy_duplicate_inventory
    deleted_count = @user.inventory_items.duplicate.delete_all
    redirect_to edit_profile_path,
                notice: deleted_count.positive? ? "Se borraron todas tus repetidas." : "No había repetidas para borrar.",
                status: :see_other
  end

  def mark_all_inventory_missing
    updated_count = @user.inventory_items.update_all(
      status: InventoryItem.statuses[:missing],
      quantity: 1,
      updated_at: Time.current
    )

    redirect_to edit_profile_path,
                notice: updated_count.positive? ? "Todas tus figuras quedaron marcadas como faltantes." : "No había figuras para actualizar.",
                status: :see_other
  end

  private
    def set_user
      @user = current_user
    end

    def profile_params
      params.require(:user).permit(:email, :username, :receive_offer_notifications, :password, :password_confirmation)
    end
end
