# Previews for RailsuiMailer, at /rails/mailers/railsui_mailer.
# The data here is made up: it only shows what each email looks like.
class RailsuiMailerPreview < ActionMailer::Preview
  def welcome
    mailer(name: "Sarah", url: url("/"),
      steps: ["Invite your teammates", "Connect your calendar", "Create your first project"]).welcome
  end

  def confirm_email
    mailer(email: "sarah@example.com", url: url("/confirm?token=preview"), expires_in: "24 hours").confirm_email
  end

  def magic_link
    mailer(url: url("/sign_in?token=preview"), expires_in: "15 minutes", request: request_details).magic_link
  end

  def sign_in_code
    mailer(code: "482 913", expires_in: "10 minutes", request: request_details).sign_in_code
  end

  def password_reset
    mailer(name: "Sarah", url: url("/passwords/preview/edit"), expires_in: "2 hours").password_reset
  end

  def password_changed
    mailer(name: "Sarah", changed_at: time(minutes: 4), request: request_details, reset_url: url("/passwords/new")).password_changed
  end

  def email_changed
    mailer(name: "Sarah", old_email: "sarah@example.com", new_email: "sarah.mitchell@example.org",
      changed_at: time(minutes: 2), support_url: url("/support")).email_changed
  end

  def new_sign_in
    mailer(name: "Sarah", request: request_details.merge(ip: "203.0.113.42"), review_url: url("/settings/sessions")).new_sign_in
  end

  def team_invite
    mailer(inviter: "Mike Sullivan", team: "Northwind Logistics", role: "Admin", url: url("/invitations/preview"),
      expires_in: "7 days").team_invite
  end

  def account_deleted
    mailer(name: "Sarah", restore_until: date(30), restore_url: url("/account/restore")).account_deleted
  end

  def receipt
    mailer(number: "R-2048", paid_on: date(0), payment_method: "Visa ending 4242",
      items: [{ name: "Team plan", detail: "Yearly, 5 seats", amount: "$480.00" }, { name: "Extra storage", detail: "100 GB", amount: "$60.00" }],
      totals: [["Subtotal", "$540.00"], ["Tax", "$0.00"], ["Total paid", "$540.00"]],
      receipt_url: url("/billing/receipts/R-2048.pdf")).receipt
  end

  def invoice
    mailer(number: "INV-1187", due_on: date(14), amount_due: "$1,250.00",
      items: [{ name: "Business plan", detail: date(0) + " to " + date(30), amount: "$1,100.00" }, { name: "Onboarding session", detail: "2 hours", amount: "$150.00" }],
      totals: [["Subtotal", "$1,250.00"], ["Tax", "$0.00"], ["Amount due", "$1,250.00"]],
      pay_url: url("/invoices/INV-1187")).invoice
  end

  def payment_failed
    mailer(amount: "$49.00", payment_method: "Visa ending 4242", plan: "Team", retry_on: date(3),
      update_url: url("/billing/payment_method")).payment_failed
  end

  def trial_ending
    mailer(name: "Sarah", ends_on: date(3), days_left: "3 days", plan: "Team, $49 a month", url: url("/billing/plans")).trial_ending
  end

  def subscription_renewal
    mailer(plan: "Team, yearly", amount: "$480.00", renews_on: date(7), payment_method: "Visa ending 4242",
      manage_url: url("/billing")).subscription_renewal
  end

  def subscription_cancelled
    mailer(plan: "Team", access_until: date(18), resubscribe_url: url("/billing/plans")).subscription_cancelled
  end

  def refund
    mailer(amount: "$49.00", payment_method: "Visa ending 4242", original_number: "Receipt R-2031", refunded_on: date(0)).refund
  end

  def mention
    mailer(author: "Jordan Hayes", where: "Q3 launch checklist", url: url("/projects/launch#comment-381"),
      comment: "@Sarah can you confirm the pricing page copy is final? Once it is, I'll schedule the announcement for Thursday morning.").mention
  end

  def digest
    mailer(period: "#{date(-7)} to #{date(-1)}", url: url("/"),
      stats: [["128", "Tasks done", "+14%"], ["9", "New members", nil], ["3.2h", "Avg. response", "-20 min"]],
      highlights: ["Q3 launch checklist is 80% done", "Jordan Hayes joined the Design team", "Two invoices are due this week"]).digest
  end

  def export_ready
    mailer(file_name: "customers-#{Date.current.iso8601}.csv", rows: "12,480", size: "2.1 MB", url: url("/exports/preview"),
      expires_in: "7 days").export_ready
  end

  def usage_limit
    mailer(resource: "Projects", used: 18, limit: 20, plan: "Starter", upgrade_url: url("/billing/plans")).usage_limit
  end

  def announcement
    mailer(title: "Recurring tasks are here", subject: "New: recurring tasks",
      intro: "Set a task to repeat daily, weekly or on a custom schedule, and it shows up on time without anyone recreating it.",
      features: [{ title: "Any schedule", body: "Every weekday, the first Monday of the month, or every 10 days." },
        { title: "Keeps its history", body: "Each repeat links back to the last, with its comments and files." }],
      url: url("/changelog/recurring-tasks"), unsubscribe_url: url("/unsubscribe/preview")).announcement
  end

  def minimal
    mailer(preheader: "A short line that shows after the subject in the inbox.", heading: "A simple email",
      body: "Write a sentence or two here. Keep one action per email when you can.",
      action_label: "Take a look", action_url: url("/")).minimal
  end

  private

  def mailer(**params)
    RailsuiMailer.with(to: "sarah@example.com", **params)
  end

  def url(path)
    "https://example.com#{path}"
  end

  def date(days)
    (Date.current + days).strftime("%B %-d, %Y")
  end

  def time(minutes:)
    (Time.current - minutes * 60).strftime("%B %-d at %-l:%M %P")
  end

  def request_details
    { time: time(minutes: 1), device: "Chrome on macOS", location: "Portland, Oregon, US" }
  end
end
