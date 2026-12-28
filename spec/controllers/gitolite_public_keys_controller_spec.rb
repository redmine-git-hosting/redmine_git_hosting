# frozen_string_literal: true

require File.expand_path('../spec_helper', __dir__)
require 'sshkey'

describe GitolitePublicKeysController do
  let(:user) { create_user 'key_owner' }
  let(:other_user) { create_user 'other_key_owner' }
  let(:admin) { create_admin_user }

  before do
    allow(controller).to receive(:create_ssh_key)
    allow(controller).to receive(:destroy_ssh_key)
  end

  describe 'self-service access' do
    before do
      set_session_user user
      allow(controller).to receive(:find_current_user).and_return(user)
      allow(user).to receive(:allowed_to_create_ssh_keys?).and_return(true)
    end

    [nil, 'current', :own_id].each do |user_id|
      context "with user_id #{user_id.inspect}" do
        let(:params_for_user) do
          user_id.nil? ? {} : { user_id: user_id == :own_id ? user.id : user_id }
        end

        it 'allows access when SSH key creation is permitted' do
          get :index, params: params_for_user
          expect(response).to have_http_status(:ok)
        end

        it 'denies access when SSH key creation is not permitted' do
          allow(user).to receive(:allowed_to_create_ssh_keys?).and_return(false)
          get :index, params: params_for_user
          expect(response).to have_http_status(:forbidden)
        end
      end
    end

    it 'treats current like the unscoped route for redirects' do
      post :create, params: { user_id: 'current' }
      expect(response).to redirect_to(controller: 'my', action: 'account')
    end

    it 'allows deleting an owned key' do
      key = create_ssh_key user_id: user.id
      delete :destroy, params: { user_id: 'current', id: key.id }
      expect(GitolitePublicKey.exists?(key.id)).to be false
      expect(controller).to have_received(:destroy_ssh_key)
    end

    it 'denies creating a key through the numeric self route without permission' do
      allow(user).to receive(:allowed_to_create_ssh_keys?).and_return(false)
      post :create, params: { user_id: user.id, create_button: 'Create' }
      expect(response).to have_http_status(:forbidden)
      expect(controller).not_to have_received(:create_ssh_key)
    end
  end

  describe 'access to another account' do
    before { set_session_user user }

    it "denies listing another user's keys" do
      get :index, params: { user_id: other_user.id }
      expect(response).to have_http_status(:forbidden)
    end

    it 'denies creating a key for another user' do
      expect do
        post :create, params: { user_id: other_user.id, create_button: 'Create',
                                gitolite_public_key: { title: 'test', key: SSHKey.generate.ssh_public_key, key_type: 0 } }
      end.not_to change(GitolitePublicKey, :count)
      expect(response).to have_http_status(:forbidden)
      expect(controller).not_to have_received(:create_ssh_key)
    end

    it 'denies deleting a key belonging to an administrator' do
      key = create_ssh_key user_id: admin.id
      expect do
        delete :destroy, params: { user_id: admin.id, id: key.id }
      end.not_to change(GitolitePublicKey, :count)
      expect(response).to have_http_status(:forbidden)
      expect(controller).not_to have_received(:destroy_ssh_key)
    end

    it 'rechecks key ownership when deleting' do
      key = create_ssh_key user_id: other_user.id
      allow(controller).to receive(:find_user) { controller.instance_variable_set(:@user, other_user) }
      delete :destroy, params: { id: key.id }
      expect(response).to have_http_status(:forbidden)
      expect(GitolitePublicKey.exists?(key.id)).to be true
      expect(controller).not_to have_received(:destroy_ssh_key)
    end
  end

  describe 'administrator access' do
    before { set_session_user admin }

    it "allows listing another user's keys" do
      get :index, params: { user_id: other_user.id }
      expect(response).to have_http_status(:ok)
    end

    it 'allows creating a key for another user' do
      expect do
        post :create, params: { user_id: other_user.id, create_button: 'Create',
                                gitolite_public_key: { title: 'test', key: SSHKey.generate.ssh_public_key, key_type: 0 } }
      end.to change { other_user.gitolite_public_keys.count }.by(1)
      expect(controller).to have_received(:create_ssh_key)
    end

    it "allows deleting another user's key" do
      key = create_ssh_key user_id: other_user.id
      delete :destroy, params: { user_id: other_user.id, id: key.id }
      expect(GitolitePublicKey.exists?(key.id)).to be false
      expect(controller).to have_received(:destroy_ssh_key)
    end

    it 'returns not found for an unknown account' do
      get :index, params: { user_id: 'missing' }
      expect(response).to have_http_status(:not_found)
    end
  end
end
