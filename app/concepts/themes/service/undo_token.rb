# frozen_string_literal: true

# What it takes to bring a deleted theme back, as a signed, expiring string: the name, the slug, the inputs (the palette
# derives from them again) and the published time. Pure: no I/O, so the flash can carry it and a crafted one reads as nil.
class Themes::Service::UndoToken
  EXPIRES_IN = 10.minutes
  PURPOSE = "theme-undo"
  FIELDS = %w[name slug inputs published_at].freeze
  private_constant :PURPOSE, :FIELDS

  def self.issue(theme) = verifier.generate(theme.attributes.slice(*FIELDS), expires_in: EXPIRES_IN, purpose: PURPOSE)

  # The snapshot hash, or nil when the token is forged, expired or empty.
  def self.read(token) = token.present? ? verifier.verified(token, purpose: PURPOSE) : nil

  def self.verifier = Rails.application.message_verifier(PURPOSE)
  private_class_method :verifier
end
