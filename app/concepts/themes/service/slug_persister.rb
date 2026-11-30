# frozen_string_literal: true

# Saves a new theme under a free slug taken from `base`. The unique index is the arbiter: a lost slug race takes the next
# free slug, a bounded number of times. True when saved; false (the errors on the theme) when invalid; a persistent
# RecordNotUnique is raised.
class Themes::Service::SlugPersister
  ATTEMPTS = 3

  def self.call(theme, base, attempt: 1)
    theme.slug = Themes::Service::UniqueSlug.call(base)
    return true if theme.save
    return call(theme, base, attempt: attempt + 1) if theme.errors.of_kind?(:slug, :taken) && attempt < ATTEMPTS

    false
  rescue ActiveRecord::RecordNotUnique
    raise if attempt >= ATTEMPTS

    call(theme, base, attempt: attempt + 1)
  end
end
