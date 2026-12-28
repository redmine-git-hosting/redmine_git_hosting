# frozen_string_literal: true

FactoryBot.define do
  factory :repository_protected_branche do
    path { 'master' }
    permissions { 'RW+' }
    association :repository, factory: :repository_gitolite, strategy: :create
  end
end
