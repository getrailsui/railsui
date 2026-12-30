module Railsui
  # Draws each email helper on its own for the Mailers > Components docs page
  class EmailDocsMailer < ActionMailer::Base
    helper Railsui::EmailHelper

    # id, name, what it's for, the ERB shown on the page, and its options.
    # preview: replaces the ERB when drawing, where the shown code needs your
    # own URLs. code_only: nothing to draw.
    COMPONENTS = [
      {
        id: "heading", name: "Heading",
        about: "Titles for the email and its sections. Use one level 1 heading at the top.",
        code: <<~'ERB',
          <%= email_heading "Your export is ready" %>
          <%= email_heading "What's in it", level: 2 %>
          <%= email_heading "Projects", level: 3 %>
        ERB
        options: [["level:", "1, 2 or 3. Defaults to 1."], ["align:", "\"left\", \"center\" or \"right\"."]]
      },
      {
        id: "text", name: "Text",
        about: "Paragraphs. Pass a block for links or bold words inside.",
        code: <<~'ERB',
          <%= email_text "We've received your request and will reply within one business day." %>
          <%= email_text do %>
            Questions? <%= email_link "Visit the help center", "https://example.com/help" %>.
          <% end %>
          <%= email_text "You're getting this because you have an account.", muted: true, size: :small %>
        ERB
        options: [["muted:", "true for secondary text."], ["size:", ":base or :small."], ["align:", "\"left\", \"center\" or \"right\"."], ["margin:", "Space below, in pixels. Defaults to 16."]]
      },
      {
        id: "button", name: "Button",
        about: "The email's main action. The whole button is clickable, in Outlook too.",
        code: <<~'ERB',
          <%= email_button "Confirm your email", "https://example.com/confirm" %>
          <%= email_button "View invoice", "https://example.com/invoice", variant: :secondary %>
        ERB
        options: [["variant:", ":primary or :secondary."], ["align:", "\"left\", \"center\" or \"right\"."], ["full_width:", "true to fill the width."]]
      },
      {
        id: "fallback-link", name: "Fallback link",
        about: "The button's link written out, for clients that block buttons. Put it under the button.",
        code: <<~'ERB',
          <%= email_fallback_link "https://example.com/confirm?token=8f2c41" %>
        ERB
        options: [["label:", "The sentence above the link."]]
      },
      {
        id: "callout", name: "Callout",
        about: "A tinted box for something the reader shouldn't miss.",
        code: <<~'ERB',
          <%= email_callout "Your card on file expires next month." %>
          <%= email_callout "Payment received. Thank you!", tone: :success %>
          <%= email_callout "Your trial ends in 3 days.", tone: :warning %>
          <%= email_callout "We couldn't charge your card.", tone: :danger %>
        ERB
        options: [["tone:", ":info, :success, :warning or :danger."], ["block", "For richer content than one line."]]
      },
      {
        id: "code", name: "Code",
        about: "A one-time code, large and spaced. It stays one string, so copy and paste work.",
        code: <<~'ERB',
          <%= email_code "482 913", note: "Expires in 10 minutes" %>
        ERB
        options: [["label:", "A line above the code."], ["note:", "A line below the code."]]
      },
      {
        id: "details", name: "Details",
        about: "Label and value rows, such as a booking, a plan or a sign-in.",
        code: <<~'ERB',
          <%= email_details [
            ["Plan", "Team, yearly"],
            ["Renews", "March 1, 2027"],
            ["Billing contact", "maria@example.com"]
          ] %>
        ERB
        options: [["rows", "An array of [label, value] pairs. Email addresses become links."]]
      },
      {
        id: "line-items", name: "Line items",
        about: "Receipts and invoices. The last total is drawn as the grand total.",
        code: <<~'ERB',
          <%= email_line_items [
            { name: "Team plan", detail: "Yearly, 5 seats", amount: "$480.00" },
            { name: "Extra storage", detail: "100 GB", amount: "$60.00" }
          ], totals: [["Subtotal", "$540.00"], ["Tax", "$0.00"], ["Total paid", "$540.00"]] %>
        ERB
        options: [["items", "Hashes with name:, amount: and an optional detail:."], ["totals:", "[label, amount] pairs. The last is the grand total."]]
      },
      {
        id: "columns", name: "Columns and stats",
        about: "Columns sit side by side and stack on phones, Outlook included. A stat is a figure with its label.",
        code: <<~'ERB',
          <%= email_columns do |row| %>
            <% row.column do %><%= email_stat "128", "New signups", change: "+14%" %><% end %>
            <% row.column do %><%= email_stat "$4,210", "Revenue" %><% end %>
            <% row.column do %><%= email_stat "3", "Open tickets" %><% end %>
          <% end %>
        ERB
        options: [["gap:", "Space between columns, in pixels. Defaults to 16."], ["change:", "On email_stat, shown after the label, such as \"+14%\"."]]
      },
      {
        id: "progress", name: "Progress",
        about: "A usage bar, such as how much of a plan's limit is used.",
        code: <<~'ERB',
          <%= email_text "9 of 10 projects used", size: :small, muted: true, margin: 8 %>
          <%= email_progress 90, tone: :warning %>
        ERB
        options: [["percent", "0 to 100."], ["tone:", ":primary, :success, :warning or :danger."]]
      },
      {
        id: "list", name: "List",
        about: "Bulleted or numbered lists, drawn as rows so they line up in every client.",
        code: <<~'ERB',
          <%= email_list ["Invite your team", "Connect your calendar", "Book your first job"], ordered: true %>
        ERB
        options: [["ordered:", "true for numbers."]]
      },
      {
        id: "quote", name: "Quote",
        about: "Someone else's words, such as a comment the reader was mentioned in.",
        code: <<~'ERB',
          <%= email_quote "Can you check the March numbers before Friday's review?" %>
        ERB
        options: [["block", "For richer content than one line."]]
      },
      {
        id: "image", name: "Image",
        about: "A responsive image. Use a full URL so it loads in every inbox.",
        code: <<~'ERB',
          <%= email_image "https://example.com/images/launch.jpg", alt: "The new dashboard", width: 536, radius: 8 %>
        ERB
        preview: <<~'ERB',
          <%= email_image image_path("tailwind-hound-thumbnail.jpg"), alt: "The new dashboard", width: 536, radius: 8 %>
        ERB
        options: [["alt:", "Required. Shown when images are off."], ["width:", "Required. The image's widest size, in pixels."], ["radius:", "Corner radius, in pixels."], ["href:", "Makes the image a link."]]
      },
      {
        id: "divider", name: "Divider and spacer",
        about: "A rule between sections, and vertical space every client respects.",
        code: <<~'ERB',
          <%= email_text "Above the rule." %>
          <%= email_divider %>
          <%= email_text "Below the rule, then 32px of space." %>
          <%= email_spacer 32 %>
        ERB
        options: [["margin:", "On email_divider, the space above and below. Defaults to 24."], ["height", "On email_spacer, in pixels. Defaults to 16."]]
      },
      {
        id: "preheader", name: "Preheader and footer note",
        about: "The preheader is the line inboxes show after the subject. The footer note sits above the links and address from email.yml.",
        code: <<~'ERB',
          <% email_preheader "Your receipt for $540.00" %>
          <% content_for :email_footer, "You're getting this because you're the billing contact." %>
        ERB
        code_only: true,
        options: [["email_preheader", "Call it once, at the top of the view."], ["content_for :email_footer", "Optional, such as why they got the email or how to unsubscribe."]]
      }
    ].freeze

    def snippet(source)
      mail(to: "preview@example.com", from: "preview@example.com", subject: "Rails UI email component") do |format|
        format.html { render inline: source, layout: "railsui/email_snippet" }
      end
    end
  end
end
