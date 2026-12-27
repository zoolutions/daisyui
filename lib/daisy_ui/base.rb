# frozen_string_literal: true

module DaisyUI
  # Base class for all DaisyUI components.
  #
  # ## Architecture Overview
  #
  # Components accept three types of arguments:
  # 1. **Modifiers** - Positional symbol arguments that map to DaisyUI CSS classes
  #    Example: Dropdown.new(:top, :hover) → "dropdown-top dropdown-hover"
  #
  # 2. **Options** - Keyword arguments for the component (as:, id:)
  #    Example: Dropdown.new(as: :div, id: "my-dropdown")
  #
  # 3. **Attributes** - Additional keyword arguments for HTML attributes (data:, aria:, class:)
  #    Example: Dropdown.new(data: {controller: "dropdown"}, class: "my-custom-class")
  #
  # ## Key Methods
  #
  # - `classes` - Builds the final CSS class string by combining base class,
  #   modifiers, responsive classes, and user-provided classes. DESTRUCTIVELY
  #   removes :class from options.
  #
  # - `attributes` - Returns the hash of HTML attributes to splat into the element.
  #   By default includes all remaining options (after :class was removed) plus :id.
  #   Override in subclasses if different behavior is needed.
  #
  # ## Typical Usage Pattern
  #
  # In a component's view_template:
  #   def view_template(&)
  #     div(class: classes, **attributes, &)
  #   end
  #
  # This renders: <div class="[generated classes]" id="..." data-...="..." ...>
  #
  class Base < Phlex::HTML
    include Variants::Rendering

    BOOLS = [true, false].freeze
    # Shared color modifiers used across multiple components
    # Maps color names to their DaisyUI background/text class combinations
    COLOR_MODIFIERS = {
      # "sm:bg-primary sm:text-primary-content"
      # "@sm:bg-primary @sm:text-primary-content"
      # "md:bg-primary md:text-primary-content"
      # "@md:bg-primary @md:text-primary-content"
      # "lg:bg-primary lg:text-primary-content"
      # "@lg:bg-primary @lg:text-primary-content"
      primary: "bg-primary text-primary-content",
      # "sm:bg-secondary sm:text-secondary-content"
      # "@sm:bg-secondary @sm:text-secondary-content"
      # "md:bg-secondary md:text-secondary-content"
      # "@md:bg-secondary @md:text-secondary-content"
      # "lg:bg-secondary lg:text-secondary-content"
      # "@lg:bg-secondary @lg:text-secondary-content"
      secondary: "bg-secondary text-secondary-content",
      # "sm:bg-accent sm:text-accent-content"
      # "@sm:bg-accent @sm:text-accent-content"
      # "md:bg-accent md:text-accent-content"
      # "@md:bg-accent @md:text-accent-content"
      # "lg:bg-accent lg:text-accent-content"
      # "@lg:bg-accent @lg:text-accent-content"
      accent: "bg-accent text-accent-content",
      # "sm:bg-neutral sm:text-neutral-content"
      # "@sm:bg-neutral @sm:text-neutral-content"
      # "md:bg-neutral md:text-neutral-content"
      # "@md:bg-neutral @md:text-neutral-content"
      # "lg:bg-neutral lg:text-neutral-content"
      # "@lg:bg-neutral @lg:text-neutral-content"
      neutral: "bg-neutral text-neutral-content",
      # "sm:bg-base-100 sm:text-base-content"
      # "@sm:bg-base-100 @sm:text-base-content"
      # "md:bg-base-100 md:text-base-content"
      # "@md:bg-base-100 @md:text-base-content"
      # "lg:bg-base-100 lg:text-base-content"
      # "@lg:bg-base-100 @lg:text-base-content"
      base_100: "bg-base-100 text-base-content",
      # "sm:bg-base-200 sm:text-base-content"
      # "@sm:bg-base-200 @sm:text-base-content"
      # "md:bg-base-200 md:text-base-content"
      # "@md:bg-base-200 @md:text-base-content"
      # "lg:bg-base-200 lg:text-base-content"
      # "@lg:bg-base-200 @lg:text-base-content"
      base_200: "bg-base-200 text-base-content",
      # "sm:bg-base-300 sm:text-base-content"
      # "@sm:bg-base-300 @sm:text-base-content"
      # "md:bg-base-300 md:text-base-content"
      # "@md:bg-base-300 @md:text-base-content"
      # "lg:bg-base-300 lg:text-base-content"
      # "@lg:bg-base-300 @lg:text-base-content"
      base_300: "bg-base-300 text-base-content",
      # "sm:bg-info sm:text-info-content"
      # "@sm:bg-info @sm:text-info-content"
      # "md:bg-info md:text-info-content"
      # "@md:bg-info @md:text-info-content"
      # "lg:bg-info lg:text-info-content"
      # "@lg:bg-info @lg:text-info-content"
      info: "bg-info text-info-content",
      # "sm:bg-success sm:text-success-content"
      # "@sm:bg-success @sm:text-success-content"
      # "md:bg-success md:text-success-content"
      # "@md:bg-success @md:text-success-content"
      # "lg:bg-success lg:text-success-content"
      # "@lg:bg-success @lg:text-success-content"
      success: "bg-success text-success-content",
      # "sm:bg-warning sm:text-warning-content"
      # "@sm:bg-warning @sm:text-warning-content"
      # "md:bg-warning md:text-warning-content"
      # "@md:bg-warning @md:text-warning-content"
      # "lg:bg-warning lg:text-warning-content"
      # "@lg:bg-warning @lg:text-warning-content"
      warning: "bg-warning text-warning-content",
      # "sm:bg-error sm:text-error-content"
      # "@sm:bg-error @sm:text-error-content"
      # "md:bg-error md:text-error-content"
      # "@md:bg-error @md:text-error-content"
      # "lg:bg-error lg:text-error-content"
      # "@lg:bg-error @lg:text-error-content"
      error: "bg-error text-error-content"
    }.freeze

    # Component registries: written by the class body (register_modifiers,
    # register_flags, `self.component_class =`) and by `inherited`, on the main
    # Ractor while the class loads; rendering only reads them. Every writer
    # assigns a new value instead of mutating the old one and freezes it as it
    # writes (Shareable.share), so a non-main Ractor can read the registries of
    # a component that loaded after boot too, and a later register_* still
    # works.
    class << self
      # rubocop:disable ThreadSafety/ClassInstanceVariable -- see above
      attr_reader :modifiers

      def modifiers=(modifiers)
        @modifiers = Shareable.share(modifiers)
      end

      def modifier_groups=(groups)
        @modifier_groups = Shareable.share(groups)
      end

      def flags=(flags)
        @flags = Shareable.share(flags)
      end

      def component_class=(component_class)
        @component_class = Shareable.share(component_class)
      end

      # What a `variants` block declared beyond modifiers: base, defaults,
      # compounds, states, `on` rules and slots (see DaisyUI::Variants).
      def variant_definitions
        @variant_definitions || Variants::EMPTY
      end

      def variant_definitions=(definitions)
        @variant_definitions = Shareable.share(definitions)
      end

      # Positional symbols a component handles itself (e.g. Dropdown's
      # :popover): accepted as modifiers, but they emit no class.
      def flags
        @flags || []
      end

      def register_flags(*names)
        self.flags = flags | names
      end

      # { group => [modifier, ...] }: modifiers in one group are alternatives
      # (sizes, colors, ...), so ClassMerge keeps only the last one.
      def modifier_groups
        @modifier_groups || {}
      end

      # Derived from the class name on first use, the same value every time.
      # Remembered on the main Ractor only (DaisyUI.finalize! derives it at
      # boot); a non-main Ractor cannot set a class ivar, so it derives it.
      def component_class
        return @component_class if instance_variable_defined?(:@component_class)

        derived = begin
          # Convert "DaisyUI::Button" -> "button"
          class_name = name.split("::").last # demodulize
          class_name.gsub(/([A-Z]+)([A-Z][a-z])/, '\1_\2')
            .gsub(/([a-z\d])([A-Z])/, '\1_\2')
            .tr("_", "-")
            .downcase.freeze
        end
        Store.main_ractor? ? (@component_class = derived) : derived
      end

      def inherited(subclass)
        super
        subclass.modifiers = (modifiers || {}).dup
        subclass.modifier_groups = modifier_groups.transform_values(&:dup)
        subclass.flags = flags.dup
        subclass.variant_definitions = variant_definitions
        # Inherit component_class if it was explicitly set
        return unless instance_variable_defined?(:@component_class)

        subclass.component_class = @component_class
      end

      # @api private Every modifier an instance accepts, built once per
      # configuration and modifiers registry and shared by every instance.
      # Both are replaced, never mutated, once frozen (configure publishes a
      # new configuration, register_modifiers assigns a new registry), so a
      # cache keyed on their identity misses after either change; the class
      # is in the key too, as Class#dup copies the ivar. Remembered on the
      # main Ractor only, and only for a frozen (published) configuration;
      # otherwise built per call.
      def modifier_map_for(configuration)
        cacheable = configuration.frozen? && Store.main_ractor?
        registry = modifiers
        if cacheable && (cached = @modifier_map_cache) &&
           cached[0].equal?(self) && cached[1].equal?(configuration) && cached[2].equal?(registry)
          return cached[3]
        end

        map = {
          skeleton: "skeleton",
          **(registry || {}),
          **configured_modifiers_for(configuration),
          **configuration.modifiers.for(component: nil)
        }.freeze
        @modifier_map_cache = [self, configuration, registry, map].freeze if cacheable
        map
      end
      # rubocop:enable ThreadSafety/ClassInstanceVariable

      # @api private Modifiers added with `config.modifiers.add(component:)`
      # for this class or any DaisyUI ancestor; the closest class wins.
      def configured_modifiers_for(configuration)
        ancestors.take_while { |klass| klass != Base }.reverse.reduce({}) do |result, klass|
          result.merge(configuration.modifiers.for(component: klass))
        end
      end

      # Registers modifiers. A Hash value declares a group of alternatives:
      #
      #   register_modifiers(
      #     size: { sm: "btn-sm", lg: "btn-lg" }, # btn-sm btn-lg merges to btn-lg
      #     wide: "btn-wide"                      # ungrouped, never conflicts
      #   )
      def register_modifiers(mods)
        flat = {}
        mods.each do |key, value|
          if value.is_a?(Hash)
            flat.merge!(value)
          else
            flat[key] = value
          end
        end

        groups = modifier_groups.transform_values { |members| members.reject { |member| flat.key?(member) } }
        mods.each do |group, value|
          groups[group] = (groups[group] || []) + value.keys if value.is_a?(Hash)
        end

        self.modifier_groups = groups.reject { |_group, members| members.empty? }
        self.modifiers = (modifiers || {}).merge(flat)
        ClassMerge.reset!
      end

      # Declares variants, compounds, defaults, states and slots; returns the
      # declarations, so `Widget.variants.schema` describes them.
      def variants(&) = Variants.build(self, &)

      # @api private Called by DaisyUI.finalize! for every component: derives
      # component_class on the main Ractor and makes sure every registry is
      # frozen for non-main Ractors.
      def finalize!
        [component_class, modifiers, modifier_groups, flags, variant_definitions].each { |registry| Shareable.share(registry) }
        self
      end
    end

    def initialize(*modifiers, as: :div, id: nil, **options)
      # Extract boolean modifiers from options (e.g., primary: true, secondary: false)
      boolean_modifiers = extract_boolean_modifiers(options)

      @modifiers = modifiers + boolean_modifiers
      @as = as
      @id = id
      # Store all keyword arguments (class, data, aria, etc.)
      # This will be processed by `classes` and `attributes` methods
      @options = options
      validate_modifiers
      super()
    end

    private

    attr_reader :modifiers, :options, :as, :id

    # Main extension points - override these in your project!

    # Builds the final CSS class string from:
    # 1. Component base class (e.g., "dropdown"), then a `variants` base
    # 2. Modifier classes (e.g., "dropdown-top")
    # 3. What a `variants` block derives: defaults, compounds, `on` states
    # 4. Responsive classes (e.g., "sm:dropdown-hover")
    # 5. User-provided classes via `class:` option
    #
    # Note: This method DESTRUCTIVELY removes :class from options
    # so it won't appear again in attributes
    def classes
      merge_classes(
        base_class,
        variant_base_classes,
        *modifier_classes,
        *variant_classes,
        *responsive_classes,
        options.delete(:class)
      )
    end

    # Returns the hash of HTML attributes to splat into the element.
    # By default, includes all options (except :class which was removed by `classes`)
    # and adds :id if provided.
    #
    # Override this method in subclasses if you need different behavior.
    # For example, Drawer overrides this to exclude :id because it uses
    # id internally for toggle/overlay elements.
    def attributes
      options.dup.merge(id: id).compact
    end

    # Later classes win over earlier conflicting ones (see DaisyUI::ClassMerge),
    # unless `DaisyUI.configure { |c| c.class_merge.enabled = false }`.
    def merge_classes(*parts)
      result = if DaisyUI.configuration.class_merge.enabled
        ClassMerge.merge(*parts)
      else
        parts.compact.join(" ")
      end
      result.empty? ? nil : result
    end

    # Core functionality
    def base_class
      # If responsive option includes `true`, base class should only appear with responsive prefix
      return nil if options[:responsive]&.values&.any? { |mods| Array(mods).include?(true) }

      apply_prefix(self.class.component_class&.to_s)
    end

    def modifier_classes
      modifiers.filter_map { |m| apply_prefix(modifier_map[m]) }
    end

    def responsive_classes
      return [] unless (resp = options.delete(:responsive))

      resp.flat_map do |breakpoint, mods|
        Array(mods).flat_map do |mod|
          # Handle `true` as a special value to apply responsive to base class
          if mod == true
            base_class_value = self.class.component_class
            next unless base_class_value

            "#{breakpoint}:#{apply_prefix(base_class_value.to_s)}"
          else
            # Get the modifier classes (may be multiple like "bg-primary text-primary-content")
            modifier_classes = modifier_map[mod]
            next unless modifier_classes

            # Split and apply breakpoint prefix to each class
            modifier_classes.split.map do |css_class|
              "#{breakpoint}:#{apply_prefix(css_class)}"
            end
          end
        end
      end.compact
    end

    # Frozen and shared by every instance (see .modifier_map_for).
    def modifier_map
      self.class.modifier_map_for(DaisyUI.configuration)
    end

    # Reports positional modifiers that are neither in modifier_map nor a
    # registered flag, and responsive ones not in modifier_map (a flag has no
    # class to prefix). See Configuration#unknown_modifiers.
    def validate_modifiers
      responsive = (options[:responsive]&.values || []).flat_map { |mods| Array(mods) }
      return if modifiers.empty? && responsive.empty?

      map_keys = modifier_map.keys
      report_unknown_modifiers(modifiers, map_keys | self.class.flags)
      report_unknown_modifiers(responsive, map_keys)
    end

    # For sub-component methods with their own modifiers, e.g. Chat#bubble:
    # `report_unknown_modifiers(modifiers, BUBBLE_MODIFIERS.keys, part: :bubble)`.
    def report_unknown_modifiers(requested, known, part: nil)
      requested.each do |modifier|
        next if !modifier.is_a?(Symbol) || known.include?(modifier)

        DaisyUI.configuration.report_unknown_modifier(component: self.class, modifier:, known:, part:)
      end
    end

    def extract_boolean_modifiers(options)
      modifier_keys = modifier_map.keys
      boolean_mods = []

      modifier_keys.each do |key|
        boolean_mods << key if options.key?(key) && BOOLS.include?(options[key]) && (options.delete(key) == true)
      end

      boolean_mods
    end

    def apply_prefix(css_class)
      return css_class unless css_class
      return css_class unless (prefix = DaisyUI.configuration.prefix)

      css_class.split.map { |c| "#{prefix}#{c}" }.join(" ")
    end

    # Helper for sub-components
    # Builds CSS classes for sub-components, merging with any custom classes
    def component_classes(*base_classes, options: self.options)
      prefixed_classes = base_classes.map { |c| apply_prefix(c) }
      merge_classes(*prefixed_classes, options.delete(:class))
    end

    def render_as(*, as:, **, &)
      if as.is_a?(Symbol)
        public_send(as, *, **, &)
      else
        render(as.new(*, **), &)
      end
    end
  end
end
