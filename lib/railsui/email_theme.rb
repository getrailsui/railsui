require "yaml"

module Railsui
  # The colours, fonts and footer details every Rails UI email is drawn with.
  #
  # An app keeps its own copy in config/railsui/email.yml, which the installer
  # writes from the chosen theme. Any key the file leaves out falls back to the
  # defaults below, so an older or partial file still renders.
  class EmailTheme
    PATH = "config/railsui/email.yml".freeze

    STYLES = %w[card flush banner].freeze

    DEFAULTS = {
      style: "card",
      font_family: "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif",
      heading_font_family: nil,
      mono_font_family: "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace",
      web_font_url: nil,
      radius: 12,
      button_radius: 8,
      width: 600,
      light: {
        background: "#f4f4f5",
        card: "#ffffff",
        border: "#e4e4e7",
        heading: "#09090b",
        text: "#3f3f46",
        muted: "#71717a",
        link: "#4f46e5",
        subtle: "#f4f4f5",
        primary: "#4f46e5",
        primary_text: "#ffffff",
        secondary: "#ffffff",
        secondary_text: "#09090b",
        secondary_border: "#d4d4d8",
        info: { background: "#eef2ff", border: "#c7d2fe", text: "#3730a3" },
        success: { background: "#ecfdf5", border: "#a7f3d0", text: "#065f46" },
        warning: { background: "#fffbeb", border: "#fde68a", text: "#92400e" },
        danger: { background: "#fef2f2", border: "#fecaca", text: "#991b1b" }
      },
      dark: {
        background: "#09090b",
        card: "#18181b",
        border: "#3f3f46",
        heading: "#fafafa",
        text: "#d4d4d8",
        muted: "#a1a1aa",
        link: "#a5b4fc",
        subtle: "#27272a",
        primary: "#5b57ee",
        primary_text: "#ffffff",
        secondary: "#27272a",
        secondary_text: "#fafafa",
        secondary_border: "#52525b",
        info: { background: "#1e1b4b", border: "#3730a3", text: "#c7d2fe" },
        success: { background: "#022c22", border: "#065f46", text: "#a7f3d0" },
        warning: { background: "#2a1d05", border: "#92400e", text: "#fde68a" },
        danger: { background: "#2a0a0a", border: "#991b1b", text: "#fecaca" }
      },
      logo: { url: nil, dark_url: nil, width: 40, height: 40, alt: nil, align: "left" },
      company: {
        name: nil,
        address: nil,
        links: []
      }
    }.freeze

    class << self
      # The theme for this app, re-read whenever the file changes
      def current
        path = Rails.root.join(PATH)
        mtime = File.exist?(path) ? File.mtime(path) : nil
        return @current if @current && @mtime == mtime

        @mtime = mtime
        @current = new(mtime ? load_file(path) : {})
      end

      def reset!
        @current = @mtime = nil
      end

      private

      def load_file(path)
        data = YAML.safe_load_file(path, aliases: false) || {}
        data.is_a?(Hash) ? data.deep_symbolize_keys : {}
      rescue Psych::Exception => e
        Rails.logger.warn("[Rails UI] #{PATH} could not be read, using the defaults: #{e.message}")
        {}
      end
    end

    attr_reader :settings

    def initialize(overrides = {})
      @settings = DEFAULTS.deep_merge(overrides.compact)
    end

    def [](key)
      settings[key]
    end

    def light(key, part = nil)
      color(:light, key, part)
    end

    def dark(key, part = nil)
      color(:dark, key, part)
    end

    def font
      settings[:font_family]
    end

    def heading_font
      settings[:heading_font_family].presence || font
    end

    def mono_font
      settings[:mono_font_family]
    end

    def width
      settings[:width].to_i
    end

    # card: content in a bordered card on a tinted page (the default)
    # flush: no card, content straight on the page, like a personal note
    # banner: a card whose top is a band of the primary colour holding the logo
    def style
      value = settings[:style].to_s
      STYLES.include?(value) ? value : "card"
    end

    def card?
      style == "card"
    end

    def flush?
      style == "flush"
    end

    def banner?
      style == "banner"
    end

    # The page colour behind everything. A flush email has no card, so the
    # page takes the card's colour.
    def page(scheme)
      color(scheme, flush? ? :card : :background, nil)
    end

    # The width left for content inside the card
    def content_width
      width - (card_padding_x * 2) - (flush? ? 0 : 2) # the card's 1px border on each side
    end

    def card_padding
      32
    end

    # Side padding of the content. Flush content lines up with the logo.
    def card_padding_x
      flush? ? 8 : 32
    end

    def radius
      settings[:radius].to_i
    end

    def button_radius
      settings[:button_radius].to_i
    end

    def logo
      settings[:logo] || {}
    end

    def company
      settings[:company] || {}
    end

    private

    def color(scheme, key, part)
      value = settings.dig(scheme, key)
      value = value[part] if part && value.is_a?(Hash)
      value
    end
  end
end
