# frozen_string_literal: true

# Saves a new theme under a free slug taken from `base`. The unique index is the arbiter: a lost slug race takes the next
# free slug, a bounded number of times. True when saved; false (the errors on the theme) when invalid; a persistent
# RecordNotUnique is raised.
class Themes::Service::SlugPersister
  ATTEMPTS = 3

  def self.call(theme, base)
    ATTEMPTS.times do |attempt|
      outcome = attempt(theme, base, last: attempt == ATTEMPTS - 1)
      return outcome unless outcome == :retry
    end
    false
  end

  # :retry when the slug was lost to another save, otherwise whether the theme saved.
  def self.attempt(theme, base, last:)
    theme.slug = Themes::Service::UniqueSlug.call(base, taken: Themes::Query::TakenSlugs.call({ base: base }).pluck(:slug))
    return true if theme.save

    theme.errors.of_kind?(:slug, :taken) && !last ? :retry : false
  rescue ActiveRecord::RecordNotUnique
    raise if last

    :retry
  end
  private_class_method :attempt
end
