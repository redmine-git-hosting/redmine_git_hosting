# frozen_string_literal: true

module DashboardBlocks
  class GitUrlsBlock < Base
    block_id 'giturls'
    label :label_repository_url_plural
    permission :manage_repository
    dashboards :project
    partial 'dashboards/blocks/git_urls'
    no_settings!
  end
end
