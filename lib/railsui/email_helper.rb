module Railsui
  # Building blocks for HTML email that hold up in Gmail, Outlook (including
  # Windows desktop), Apple Mail, Yahoo and the phone apps.
  #
  # Every helper writes table-based markup with its styles inline, because Gmail
  # and Outlook drop or ignore much of a <style> block. Each element also carries
  # an rui-email-* class, which the layout's <style> uses only for what inline
  # styles cannot do: dark mode and stacking on small screens.
  #
  # Add it to a mailer with `helper Railsui::EmailHelper`. Colours and fonts come
  # from config/railsui/email.yml (see Railsui::EmailTheme).
  module EmailHelper
    TONES = %i[info success warning danger].freeze

    def email_theme
      @email_theme ||= Railsui::EmailTheme.current
    end

    # The line inboxes show after the subject. Call it once, at the top of a template.
    def email_preheader(text)
      content_for(:email_preheader, text)
      nil
    end

    def email_heading(text = nil, level: 1, align: nil, &block)
      sizes = { 1 => [26, 34], 2 => [20, 28], 3 => [17, 26] }
      size, line = sizes.fetch(level, sizes[2])
      content_tag("h#{level}", text || capture(&block),
        class: "rui-email-heading rui-email-heading-#{level}",
        style: css(
          "margin" => (level == 3 ? "0 0 8px" : "0 0 16px"),
          "font-family" => email_theme.heading_font,
          "font-size" => "#{size}px",
          "line-height" => "#{line}px",
          "font-weight" => "700",
          "letter-spacing" => (level == 1 ? "-0.01em" : nil),
          "color" => email_theme.light(:heading),
          "text-align" => align
        ))
    end

    # A paragraph. muted: true for secondary text, size: :small for fine print.
    def email_text(text = nil, muted: false, size: :base, align: nil, margin: 16, &block)
      font_size, line = size == :small ? [13, 20] : [16, 26]
      content_tag(:p, text || capture(&block),
        class: muted ? "rui-email-muted" : "rui-email-text",
        style: css(
          "margin" => "0 0 #{margin}px",
          "font-family" => email_theme.font,
          "font-size" => "#{font_size}px",
          "line-height" => "#{line}px",
          "color" => muted ? email_theme.light(:muted) : email_theme.light(:text),
          "text-align" => align
        ))
    end

    def email_link(text, url, **options)
      link_to(text, url, **options,
        class: "rui-email-link",
        style: css("color" => email_theme.light(:link), "text-decoration" => "underline", "font-weight" => "500"))
    end

    # A button that is fully clickable in every client, including Outlook on
    # Windows, without VML. variant: :primary or :secondary. full_width: true on
    # small actions that should fill the card.
    def email_button(label, url, variant: :primary, align: "left", full_width: false)
      primary = variant.to_sym != :secondary
      bg = primary ? email_theme.light(:primary) : email_theme.light(:secondary)
      fg = primary ? email_theme.light(:primary_text) : email_theme.light(:secondary_text)
      border = primary ? bg : email_theme.light(:secondary_border)
      klass = primary ? "rui-email-button" : "rui-email-button-secondary"
      radius = "#{email_theme.button_radius}px"

      ghost = ->(side) { "<!--[if mso]><i style=\"mso-font-width:-100%;mso-text-raise:#{side == :left ? 22 : 0}pt;letter-spacing:22px\">&#8202;</i><![endif]-->".html_safe }

      link = content_tag(:a,
        safe_join([ghost.call(:left), content_tag(:span, label, style: "mso-text-raise:11pt;"), ghost.call(:right)]),
        href: url,
        target: "_blank",
        class: klass,
        style: css(
          "display" => full_width ? "block" : "inline-block",
          "padding" => "12px 22px",
          "mso-padding-alt" => "0",
          "font-family" => email_theme.font,
          "font-size" => "16px",
          "line-height" => "20px",
          "font-weight" => "600",
          "text-align" => "center",
          "text-decoration" => "none",
          "color" => fg,
          "background-color" => bg,
          "border" => "1px solid #{border}",
          "border-radius" => radius
        ))

      cell = content_tag(:td, link, align: "center", bgcolor: bg, class: klass,
        style: css("border-radius" => radius, "background-color" => bg))
      button = presentation_table(content_tag(:tr, cell), width: (full_width ? "100%" : nil))
      # A full-width row holds the button, so the text after it never wraps beside it
      presentation_table(content_tag(:tr, content_tag(:td, button, align: align, style: "padding:4px 0 16px;")), width: "100%")
    end

    # Kept for templates written before email_button
    def email_action(action, url, options = {})
      email_button(action, url,
        variant: options[:theme].to_s == "secondary" ? :secondary : :primary,
        align: options[:align] || "left",
        full_width: options[:fullwidth] || false)
    end

    # A tinted box for something the reader should not miss.
    # tone: :info, :success, :warning or :danger
    def email_callout(text = nil, tone: :info, &block)
      tone = TONES.include?(tone.to_sym) ? tone.to_sym : :info
      body = if text
        content_tag(:p, text, class: "rui-email-callout-#{tone}-text",
          style: css("margin" => "0", "font-family" => email_theme.font, "font-size" => "15px", "line-height" => "24px", "color" => email_theme.light(tone, :text)))
      else
        capture(&block)
      end
      cell = content_tag(:td, body,
        class: "rui-email-callout-#{tone} rui-email-callout-#{tone}-text",
        style: css(
          "padding" => "16px 20px",
          "font-family" => email_theme.font,
          "font-size" => "15px",
          "line-height" => "24px",
          "color" => email_theme.light(tone, :text),
          "background-color" => email_theme.light(tone, :background),
          "border" => "1px solid #{email_theme.light(tone, :border)}",
          "border-radius" => "#{[email_theme.radius - 4, 4].max}px"
        ))
      presentation_table(content_tag(:tr, cell), width: "100%", style: "margin:0 0 16px;")
    end

    def email_divider(margin: 24)
      cell = content_tag(:td, "&nbsp;".html_safe,
        class: "rui-email-divider",
        style: css("font-size" => "1px", "line-height" => "1px", "height" => "1px", "border-top" => "1px solid #{email_theme.light(:border)}"))
      presentation_table(content_tag(:tr, cell), width: "100%", style: "margin:#{margin}px 0;")
    end

    # Vertical space that every client respects
    def email_spacer(height = 16)
      cell = content_tag(:td, "&nbsp;".html_safe, height: height,
        style: css("height" => "#{height}px", "font-size" => "#{height}px", "line-height" => "#{height}px"))
      presentation_table(content_tag(:tr, cell), width: "100%")
    end

    # Kept for templates written before email_spacer
    def spacer(amount = 16)
      email_spacer(amount)
    end

    # A one-time code, large and spaced so it reads and copies cleanly. It stays
    # one string, so copy and paste and phone autofill keep working.
    # email_code "482 913", note: "Expires in 10 minutes"
    def email_code(code, label: nil, note: nil)
      t = email_theme
      small = ->(text, margin) {
        content_tag(:div, text, class: "rui-email-muted",
          style: css("margin" => margin, "font-family" => t.font, "font-size" => "13px", "line-height" => "20px",
            "color" => t.light(:muted), "letter-spacing" => "0"))
      }
      # Letter spacing also trails the last digit, so the left padding evens it out
      digits = content_tag(:div, code, class: "rui-email-code-digits",
        style: css("padding-left" => "6px", "font-family" => t.heading_font, "font-size" => "34px", "line-height" => "42px",
          "font-weight" => "600", "letter-spacing" => "6px", "font-variant-numeric" => "tabular-nums",
          "color" => t.light(:heading), "white-space" => "nowrap"))
      box = content_tag(:td, safe_join([(small.(label, "0 0 6px") if label), digits, (small.(note, "6px 0 0") if note)].compact),
        align: "center",
        class: "rui-email-code",
        style: css(
          "padding" => "20px 36px",
          "background-color" => t.light(:card),
          "border" => "1px solid #{t.light(:border)}",
          "border-radius" => "#{[t.radius - 2, 6].max}px",
          "color" => t.light(:heading)
        ))
      inner = presentation_table(content_tag(:tr, box), align: "center", style: "border-collapse:separate;")
      outer = content_tag(:td, inner, align: "center", style: "padding:8px 0 24px;")
      presentation_table(content_tag(:tr, outer), width: "100%")
    end

    # Label and value pairs, such as a booking or an account change:
    # email_details([["Plan", "Pro, yearly"], ["Renews", "March 1, 2027"]])
    def email_details(rows)
      trs = rows.each_with_index.map do |(label, value), i|
        border = i.zero? ? nil : "1px solid #{email_theme.light(:border)}"
        content_tag(:tr, safe_join([
          content_tag(:td, label, class: "rui-email-muted rui-email-row",
            style: css("padding" => "10px 16px 10px 0", "border-top" => border, "font-family" => email_theme.font,
              "font-size" => "14px", "line-height" => "20px", "color" => email_theme.light(:muted), "vertical-align" => "top")),
          content_tag(:td, detail_value(value), align: "right", class: "rui-email-heading rui-email-row",
            style: css("padding" => "10px 0", "border-top" => border, "font-family" => email_theme.font,
              "font-size" => "14px", "line-height" => "20px", "font-weight" => "600", "color" => email_theme.light(:heading), "text-align" => "right"))
        ]))
      end
      presentation_table(safe_join(trs), width: "100%", style: "margin:0 0 16px;")
    end

    # A receipt or invoice:
    # email_line_items([{ name: "Pro plan", detail: "Yearly", amount: "$290.00" }],
    #                  totals: [["Tax", "$0.00"], ["Total", "$290.00"]])
    # The last total is drawn as the grand total.
    def email_line_items(items, totals: [])
      cell = ->(content, align: "left", muted: false, strong: false, top: true, padding: "12px 0") {
        content_tag(:td, content, align: align,
          class: [muted ? "rui-email-muted" : "rui-email-heading", "rui-email-row"].join(" "),
          style: css("padding" => padding, "border-top" => (top ? "1px solid #{email_theme.light(:border)}" : nil),
            "font-family" => email_theme.font, "font-size" => strong ? "16px" : "14px", "line-height" => "20px",
            "font-weight" => strong ? "700" : (muted ? "400" : "500"),
            "color" => muted ? email_theme.light(:muted) : email_theme.light(:heading),
            "text-align" => align, "vertical-align" => "top"))
      }

      rows = items.map do |item|
        name = item[:detail].present? ? safe_join([item[:name], tag.br, content_tag(:span, item[:detail], class: "rui-email-muted",
          style: css("font-weight" => "400", "font-size" => "13px", "color" => email_theme.light(:muted)))]) : item[:name]
        content_tag(:tr, safe_join([cell.call(name), cell.call(item[:amount], align: "right")]))
      end

      totals.each_with_index do |(label, amount), i|
        grand = i == totals.size - 1
        rows << content_tag(:tr, safe_join([
          cell.call(label, muted: !grand, strong: grand, top: i.zero? || grand, padding: grand ? "14px 0 4px" : "8px 0"),
          cell.call(amount, align: "right", muted: !grand, strong: grand, top: i.zero? || grand, padding: grand ? "14px 0 4px" : "8px 0")
        ]))
      end

      presentation_table(safe_join(rows), width: "100%", style: "margin:0 0 16px;")
    end

    # A bulleted or numbered list. Lists render unevenly across clients, so this
    # draws each item as a table row.
    def email_list(items, ordered: false)
      rows = items.each_with_index.map do |item, i|
        marker = ordered ? "#{i + 1}." : "&bull;".html_safe
        content_tag(:tr, safe_join([
          content_tag(:td, marker, width: 24, class: "rui-email-muted",
            style: css("padding" => "0 0 8px", "font-family" => email_theme.font, "font-size" => "16px", "line-height" => "26px", "color" => email_theme.light(:muted), "vertical-align" => "top")),
          content_tag(:td, item, class: "rui-email-text",
            style: css("padding" => "0 0 8px", "font-family" => email_theme.font, "font-size" => "16px", "line-height" => "26px", "color" => email_theme.light(:text)))
        ]))
      end
      presentation_table(safe_join(rows), width: "100%", style: "margin:0 0 8px;")
    end

    def email_image(src, alt:, width:, height: nil, radius: nil, href: nil)
      img = image_tag(src, alt: alt, width: width, height: height, border: 0,
        style: css("display" => "block", "width" => "100%", "max-width" => "#{width}px", "height" => "auto",
          "border" => "0", "outline" => "none", "text-decoration" => "none",
          "border-radius" => (radius ? "#{radius}px" : nil)))
      img = link_to(img, href, target: "_blank") if href
      presentation_table(content_tag(:tr, content_tag(:td, img)), width: "100%", style: "margin:0 0 16px;")
    end

    # Columns that sit side by side on wide screens and stack on phones.
    #
    #   <%= email_columns do |row| %>
    #     <% row.column do %>...<% end %>
    #     <% row.column do %>...<% end %>
    #   <% end %>
    def email_columns(gap: 16, &block)
      row = ColumnRow.new
      capture(row) { |r| block.call(r) }
      columns = row.columns.map { |c| capture(&c) }
      return "".html_safe if columns.empty?

      count = columns.size
      inner = email_theme.content_width
      col_width = ((inner - (gap * (count - 1))) / count.to_f).floor

      parts = ["<!--[if mso]><table role=\"presentation\" width=\"100%\" cellpadding=\"0\" cellspacing=\"0\" border=\"0\"><tr><![endif]-->".html_safe]
      columns.each_with_index do |content, i|
        last = i == count - 1
        parts << "<!--[if mso]><td width=\"#{col_width}\" valign=\"top\"#{last ? '' : " style=\"padding-right:#{gap}px\""}><![endif]-->".html_safe
        parts << content_tag(:div, content,
          class: "rui-email-column",
          style: css("display" => "inline-block", "width" => "100%", "max-width" => "#{col_width}px",
            "vertical-align" => "top", "font-size" => "16px", "margin-right" => (last ? nil : "#{gap}px")))
        parts << "<!--[if mso]></td><![endif]-->".html_safe
      end
      parts << "<!--[if mso]></tr></table><![endif]-->".html_safe

      cell = content_tag(:td, safe_join(parts), style: "font-size:0;line-height:0;text-align:left;")
      presentation_table(content_tag(:tr, cell), width: "100%", style: "margin:0 0 0;")
    end

    # Collects the columns of email_columns
    class ColumnRow
      attr_reader :columns

      def initialize
        @columns = []
      end

      def column(&block)
        @columns << block
        nil
      end
    end

    # The name emails sign with: email.yml's company name, or the app's name
    def email_app_name
      email_theme.company[:name].presence || Railsui.config.application_name
    end

    # The link written out, under a button, for clients that block buttons
    def email_fallback_link(url, label: "Button not working? Paste this link into your browser:")
      content_tag(:p, safe_join([label, tag.br, link_to(url, url, class: "rui-email-link",
          style: css("color" => email_theme.light(:link), "text-decoration" => "underline", "word-break" => "break-all"))]),
        class: "rui-email-muted",
        style: css("margin" => "0 0 16px", "font-family" => email_theme.font, "font-size" => "13px",
          "line-height" => "20px", "color" => email_theme.light(:muted), "word-break" => "break-all"))
    end

    # A figure with its label, for summaries: email_stat("128", "Jobs done", change: "+12%")
    def email_stat(value, label, change: nil)
      safe_join([
        content_tag(:p, value, class: "rui-email-heading",
          style: css("margin" => "0", "font-family" => email_theme.heading_font, "font-size" => "26px",
            "line-height" => "32px", "font-weight" => "700", "color" => email_theme.light(:heading))),
        content_tag(:p, safe_join([label, (change ? " · #{change}" : nil)].compact), class: "rui-email-muted",
          style: css("margin" => "2px 0 0", "font-family" => email_theme.font, "font-size" => "13px",
            "line-height" => "20px", "color" => email_theme.light(:muted)))
      ])
    end

    # A bar showing how much of something is used, such as a plan's limit
    def email_progress(percent, tone: :primary)
      percent = percent.to_f.clamp(0, 100).round
      fill = tone.to_sym == :primary ? email_theme.light(:primary) : email_theme.light(tone, :text)
      cells = [content_tag(:td, "&nbsp;".html_safe, width: "#{[percent, 1].max}%", bgcolor: fill,
        class: (tone.to_sym == :primary ? "rui-email-button" : "rui-email-callout-#{tone}-fill"),
        style: css("height" => "8px", "font-size" => "1px", "line-height" => "1px", "background-color" => fill,
          "border-radius" => "4px"))]
      if percent < 100
        cells << content_tag(:td, "&nbsp;".html_safe, class: "rui-email-code",
          style: css("height" => "8px", "font-size" => "1px", "line-height" => "1px",
            "background-color" => email_theme.light(:subtle), "border-radius" => "4px"))
      end
      presentation_table(content_tag(:tr, safe_join(cells)), width: "100%", style: "margin:0 0 16px;")
    end

    # Someone else's words, such as a comment the reader was mentioned in
    def email_quote(text = nil, &block)
      cell = content_tag(:td, text || capture(&block),
        class: "rui-email-code rui-email-text",
        style: css("padding" => "14px 18px", "font-family" => email_theme.font, "font-size" => "15px",
          "line-height" => "24px", "color" => email_theme.light(:text),
          "background-color" => email_theme.light(:subtle), "border-radius" => "#{[email_theme.radius - 4, 4].max}px"))
      presentation_table(content_tag(:tr, cell), width: "100%", style: "margin:0 0 16px;")
    end

    # The logo from email.yml, with its dark version swapped in for dark mode.
    # Falls back to the app's name when there is no logo or no absolute URL for it.
    # The logo, or the app's name when there's no logo URL. On the banner style
    # it sits on the primary colour, so the dark-mode logo is used if there is one.
    def email_logo(banner: false)
      logo = email_theme.logo
      name = email_theme.company[:name].presence || Railsui.config.application_name
      light = email_asset_url(logo[:url])
      dark = email_asset_url(logo[:dark_url])
      margin = { "center" => "0 auto", "right" => "0 0 0 auto" }.fetch(logo[:align].to_s, "0")

      unless light || (banner && dark)
        return content_tag(:span, name, class: banner ? "rui-email-logo-banner" : "rui-email-logo-text",
          style: css("font-family" => email_theme.heading_font, "font-size" => "18px", "line-height" => "24px",
            "font-weight" => "700", "color" => email_theme.light(banner ? :primary_text : :heading)))
      end

      img = ->(src, klass) {
        image_tag(src, alt: logo[:alt].presence || name, width: logo[:width], height: logo[:height], border: 0, class: klass,
          style: css("display" => "block", "margin" => margin, "width" => "#{logo[:width]}px", "height" => "auto",
            "border" => "0", "outline" => "none", "text-decoration" => "none"))
      }
      return img.call(dark || light, nil) if banner
      return img.call(light, nil) unless dark

      safe_join([
        img.call(light, "rui-email-logo-light"),
        content_tag(:div, img.call(dark, nil), class: "rui-email-logo-dark",
          style: "display:none;max-height:0;overflow:hidden;mso-hide:all;")
      ])
    end

    # An absolute URL for an image, which every email client needs. A path to an
    # asset becomes a URL when config.action_mailer.asset_host is set.
    def email_asset_url(src)
      return nil if src.blank?
      return src if src.to_s.match?(%r{\Ahttps?://})

      url = image_url(src)
      url if url.to_s.match?(%r{\Ahttps?://})
    rescue StandardError
      nil
    end

    # A table that only lays things out, which screen readers should skip
    def presentation_table(rows, width: nil, align: nil, style: nil)
      content_tag(:table, rows, role: "presentation", border: 0, cellpadding: 0, cellspacing: 0,
        width: width, align: align, style: style)
    end

    private

    # Email apps turn a bare address into a blue underlined link. Linking it
    # ourselves keeps the colour and weight of the other values.
    def detail_value(value)
      return value unless value.is_a?(String) && !value.html_safe? && value.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)

      mail_to(value, value, class: "rui-email-heading",
        style: css("color" => email_theme.light(:heading), "text-decoration" => "none", "font-weight" => "600"))
    end

    def css(rules)
      rules.filter_map { |k, v| "#{k}:#{v}" unless v.nil? || v == "" }.join(";")
    end
  end
end
