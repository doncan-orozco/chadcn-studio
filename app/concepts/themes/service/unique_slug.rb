# frozen_string_literal: true

# A slug base -> the base when no theme has it, else the first free `base-N` (N from 2).
class Themes::Service::UniqueSlug
  def self.call(base)
    return base unless Theme.exists?(slug: base)

    suffix = (2..).find { |number| !Theme.exists?(slug: "#{base}-#{number}") }
    "#{base}-#{suffix}"
  end
end
