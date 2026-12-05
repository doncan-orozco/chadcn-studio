# frozen_string_literal: true

# What the editor says about one generation: pending, done (with the model's rationale) or failed with a reason a person can act on.
class Generations::Presenter::Status < Core::Presenter::Base
  PROMPT_LIMIT = 2000

  SETUP_SUMMARY = "Describing a theme is not set up in this studio."
  private_constant :SETUP_SUMMARY

  MESSAGES = {
    "refused" => "Claude declined this prompt. Try describing the theme differently.",
    "unavailable" => "Generation is unavailable right now. Try again in a moment.",
    "contrast" => "The generated colors do not meet the contrast bar. Try another prompt or adjust the theme by hand.",
    "invalid" => "Claude's answer was not a usable palette. Try another prompt.",
    "busy" => "A theme is already being generated. Wait for it to finish.",
    "throttled" => "Too many generations in a short time. Try again in a minute.",
    "capped" => "The studio has reached its hourly generation limit, try again later.",
    "not_configured" => "#{SETUP_SUMMARY} Set ANTHROPIC_API_KEY and restart the studio to let Claude pick the colors from your words.",
    "prompt" => "Describe the theme in 1 to #{PROMPT_LIMIT} characters."
  }.freeze
  private_constant :MESSAGES

  # Failures where sending the same description again now cannot help (nothing is set up, a limit is hit, a run is going, or the text itself is rejected).
  UNRETRYABLE = %w[not_configured capped throttled busy prompt].freeze
  private_constant :UNRETRYABLE

  # The note a page shows in place of the way to describe when the studio has no API key.
  def self.setup_note = MESSAGES.fetch("not_configured")

  # The first sentence of that note alone, for a page that only says it and leaves the operator step to the others.
  def self.setup_summary = SETUP_SUMMARY

  # `failure` is a code for a generation that never started (a prompt that was refused by the form).
  def initialize(generation, failure: nil)
    super(generation)
    @failure = failure
  end

  # Read once: the deadline is a clock, and state, message and retryable? must agree within one render.
  def failed?
    return @failed if defined?(@failed)

    @failed = @failure.present? || super || Generations::Service::Deadline.abandoned?(__getobj__)
  end

  def state
    return :failed if failed?
    return :done if completed?

    :pending
  end

  def message
    case state
    when :pending then "Generating a theme from your prompt..."
    when :done then rationale.presence || "Theme generated."
    else MESSAGES.fetch(failure_code, MESSAGES["unavailable"])
    end
  end

  # A failure the person can answer by submitting the description again.
  def retryable? = failed? && UNRETRYABLE.exclude?(failure_code)

  # Nothing is wrong with the description: the studio needs an operator step, so it is told as a note, not an error.
  def setup_needed? = failed? && failure_code == "not_configured"

  # A failure shown as an error: everything but a studio that only needs its API key set.
  def alert? = failed? && !setup_needed?

  def rationale = inputs.is_a?(Hash) ? inputs["rationale"].to_s[0, 280] : ""

  private

  def failure_code = (@failure || error_code).to_s
end
