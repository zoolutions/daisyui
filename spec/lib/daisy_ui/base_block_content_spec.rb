# frozen_string_literal: true

# A block given to a component, or to a method of it that takes one, must reach
# the page. Phlex 3 passes a block given to `new` to `initialize`, which drops
# it without an error, so a component is rendered with
# `render(Component.new(...), &)`, never `render Component.new(..., &)`.
# Every component and every such method is covered: a new one is picked up here.
RSpec.describe DaisyUI::Base do
  # Void elements, parts whose markup is fixed, and Accordion#title, which is
  # called before the render (accordion_spec covers it).
  no_content = %w[
    Checkbox FileInput Input Otp Radio Range TabWithContent Toggle
    Drawer#toggle Filter#reset Modal#backdrop Accordion#title
  ]
  # Methods whose component picks another way to render them.
  modes = { Dropdown: [[], [:tap_to_close], [:popover]], Tooltip: [[], [:popover]] }

  let(:required_options) do
    {
      Accordion: { name: "faq" }, Drawer: { id: "drawer" }, Modal: { id: "modal" }, RadialProgress: { value: 50 },
      Tab: { id: "tabs" }, TabWithContent: { id: "tabs", content: nil }
    }
  end

  components = DaisyUI.constants.sort.filter_map do |name|
    component = DaisyUI.const_get(name)
    [name, component] if component.is_a?(Class) && component < described_class
  end

  components.each do |name, component|
    (modes[name] || [[]]).each do |modifiers|
      describe [name, *modifiers].join(" ") do
        let(:instance) { component.new(*modifiers, **required_options.fetch(name, {})) }

        # A collapsible submenu raises without a title.
        def add_title = (instance.title { "Title" } if instance.is_a?(DaisyUI::CollapsibleSubMenu))

        unless no_content.include?(name.to_s)
          it "renders its block" do
            html = render(instance) do
              add_title
              instance.span { "the content" }
            end

            expect(html).to include("<span>the content</span>")
          end
        end

        block_methods = component.public_instance_methods(false) - [:view_template]
        block_methods.select! { |method| component.instance_method(method).parameters.any? { |type, _| type == :block } }

        block_methods.sort.each do |method|
          next if no_content.include?("#{name}##{method}")

          it "renders the block given to ##{method}" do
            html = render(instance) do
              add_title unless method == :title
              instance.public_send(method) { instance.span { "the content" } }
            end

            expect(html).to include("<span>the content</span>")
          end
        end
      end
    end
  end

  it "renders the block given to a component that Dropdown#content renders as" do
    html = render(DaisyUI::Dropdown.new) do |dropdown|
      dropdown.content(as: DaisyUI::Card) { |card| card.body { "the content" } }
    end

    expect(html).to include('<div class="card-body">the content</div>')
  end

  [[], [:collapsible]].each do |modifiers|
    context "when a #{[*modifiers, 'submenu'].join(' ')} has an item without a block" do
      it "renders the empty item" do
        html = render(DaisyUI::Menu.new) do |menu|
          menu.submenu(*modifiers) do |submenu|
            submenu.title { "Title" }
            submenu.item(:active)
            submenu.item { "Item" }
          end
        end

        expect(html).to include('<li class="menu-active"></li><li>Item</li>')
      end
    end

    it "renders the block given to MenuItem##{['submenu', *modifiers].join(' ')}" do
      html = render(DaisyUI::MenuItem.new) do |item|
        item.submenu(*modifiers) do |submenu|
          submenu.title { "Title" }
          submenu.item { "the content" }
        end
      end

      expect(html).to include("<li>the content</li>")
    end

    it "renders the block given to Menu##{['submenu', *modifiers].join(' ')}" do
      html = render(DaisyUI::Menu.new) do |menu|
        menu.submenu(*modifiers) { |submenu| submenu.title { "the content" } }
      end

      expect(html).to include("the content")
    end
  end
end
