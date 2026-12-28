# frozen_string_literal: true

FactoryBot.define do
  factory :repository_deployment_credential do
    perm { 'RW+' }
    association :repository, factory: :repository_gitolite, strategy: :create
    association :user, strategy: :create
    association :gitolite_public_key, strategy: :create
  end
end
