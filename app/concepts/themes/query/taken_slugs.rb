# frozen_string_literal: true

# The themes whose slug is `base` or `base-<anything>`: every slug that can stand in the way of a free `base-N`.
# Filter: `base` (the slug base).
class Themes::Query::TakenSlugs < ApplicationQuery
  base_scope { Theme.all }

  pipeline :sharing_the_base

  private

  def sharing_the_base(current_scope)
    base = filters[:base].to_s
    prefix = "#{ActiveRecord::Base.sanitize_sql_like(base)}-%"
    current_scope.where(slug: base).or(current_scope.where(Theme.arel_table[:slug].matches(prefix, "\\")))
  end
end
