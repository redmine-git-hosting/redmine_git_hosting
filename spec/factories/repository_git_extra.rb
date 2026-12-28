# frozen_string_literal: true

FactoryBot.define do
  factory :repository_git_extra do
    git_http { 0 }
    default_branch { 'master' }
    association :repository, factory: :repository_gitolite, strategy: :create
    key { RedmineGitHosting::Utils::Crypto.generate_secret 64 }
  end
end
