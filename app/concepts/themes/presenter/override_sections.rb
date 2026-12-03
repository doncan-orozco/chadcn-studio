# frozen_string_literal: true

# The Advanced fields of one mode in sections: the three a person pins most first ("Most used"), then the sidebar groups in the
# sidebar's order under the sidebar's names. The brand group is the exception: its primary and ring are in "Most used", so its
# section is titled after the one field left. Wraps the advanced group; a variable no section names is not shown.
class Themes::Presenter::OverrideSections < Core::Presenter::Base
  MOST_USED = "most-used"
  GROUPS = Themes::Presenter::Group::DEFINITIONS.except("advanced").freeze
  LABELS = { MOST_USED => "Most used" }.merge(GROUPS.transform_values { |definition| definition[:label] }, "brand" => Themes::Presenter::Variable.label("primary-foreground")).freeze
  SECTION_BY_VARIABLE = GROUPS.each_with_object({}) { |(key, definition), index| definition[:variables].each { |variable| index[variable] = key } }
                              .merge(Themes::Presenter::Group::PINNED_FIRST.index_with(MOST_USED)).freeze

  private_constant :GROUPS, :LABELS, :SECTION_BY_VARIABLE

  Section = Data.define(:key, :label, :overrides)

  # The element the derivation stream updates inside one mode's panel; the Tabs around it stay, so the chosen mode survives.
  def panel_id(mode) = "advanced-overrides-#{mode}"

  # The sections of the mode that have at least one field, each with its fields in the order the group gives them.
  def sections(mode)
    by_section = overrides(mode).group_by { |override| SECTION_BY_VARIABLE[override.name.delete_prefix("--")] }
    LABELS.filter_map { |key, label| Section.new(key: key, label: label, overrides: by_section[key]) if by_section[key] }
  end
end
