require 'rails_helper'

RSpec.describe 'Profiles', type: :request do
  describe 'GET /perfil/edit' do
    it 'shows the offer notification preference in the profile form' do
      user = create(:user, receive_offer_notifications: false)

      sign_in_as(user)

      get edit_profile_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('user_receive_offer_notifications')
      expect(response.body).to include('Recibir correos con propuestas de intercambio')
    end
  end

  describe 'PATCH /perfil' do
    it 'updates the offer notification preference' do
      user = create(:user, receive_offer_notifications: false)

      sign_in_as(user)

      patch profile_path, params: {
        user: {
          username: user.username,
          email: user.email,
          receive_offer_notifications: '1',
          password: '',
          password_confirmation: ''
        }
      }

      expect(response).to redirect_to(edit_profile_path)
      expect(user.reload.receive_offer_notifications).to be(true)
    end
  end
end
