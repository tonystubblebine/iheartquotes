class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # In production everything, the API included, lives at one hostname
  # (config.x.canonical_host): other hostnames (the fly.dev address, www) redirect
  # there, and links the app builds (permalinks, share images) always use it.
  # Unset elsewhere.
  before_action :redirect_to_canonical_host

  helper_method :canonical_base

  private

  def canonical_host
    Rails.configuration.x.canonical_host.presence
  end

  # "https://iheartquotes.com", or this request's own origin when there is no canonical host.
  def canonical_base
    canonical_host ? "https://#{canonical_host}" : request.base_url
  end

  def default_url_options
    canonical_host ? { host: canonical_host, protocol: "https" } : {}
  end

  def redirect_to_canonical_host
    return if canonical_host.nil? || request.host == canonical_host

    redirect_to "#{canonical_base}#{request.fullpath}", status: :moved_permanently, allow_other_host: true
  end
end
