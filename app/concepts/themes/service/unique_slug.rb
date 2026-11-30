# frozen_string_literal: true

# A slug base and the slugs already taken -> the base when free, else the first free `base-N` (N from 2). Pure.
class Themes::Service::UniqueSlug
  def self.call(base, taken:)
    taken = taken.to_set
    return base unless taken.include?(base)

    "#{base}-#{(2..).find { |number| !taken.include?("#{base}-#{number}") }}"
  end
end
