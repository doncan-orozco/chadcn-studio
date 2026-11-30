# frozen_string_literal: true

# The undo of a delete: the snapshot a restore needs (name, slug, inputs, published time: the palette derives from the
# inputs again) lives in a store under a key; the token is that key, signed and expiring, so a crafted one reads as nil.
# The token is all the flash carries, which keeps the 4 KB session cookie small however many variables are pinned.
# No store and no DB here (the app's message verifier is the only thing it reads).
class Themes::Service::UndoToken
  EXPIRES_IN = 10.minutes
  PURPOSE = "theme-undo"
  FIELDS = %w[name slug inputs published_at].freeze
  private_constant :PURPOSE, :FIELDS

  def self.snapshot(theme) = theme.attributes.slice(*FIELDS)

  def self.store_key(key) = "themes/undo/#{key}"

  def self.issue(key) = verifier.generate(key, expires_in: EXPIRES_IN, purpose: PURPOSE)

  # The key the token was issued for, or nil when the token is forged, expired or empty.
  def self.read(token) = token.present? ? verifier.verified(token, purpose: PURPOSE) : nil

  def self.verifier = Rails.application.message_verifier(PURPOSE)
  private_class_method :verifier
end
