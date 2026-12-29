# Starting points for the emails most apps send, built with Rails UI's email
# helpers and layout. Each action takes its data as params, for example:
#
#   RailsuiMailer.with(to: user.email, name: user.first_name, url: edit_password_url(token)).password_reset.deliver_later
#
# Preview them all at /rails/mailers/railsui_mailer. To use one in your own
# mailer, copy its action and its two views (app/views/railsui_mailer/<name>.*).
# Colours, fonts, logo and footer live in config/railsui/email.yml.
class RailsuiMailer < ApplicationMailer
  layout "railsui/email"

  ## Account

  def welcome
    assign :name, :url, :steps
    mail to: params[:to], subject: "Welcome to #{app_name}"
  end

  def confirm_email
    assign :email, :url, :expires_in
    mail to: params[:to], subject: "Confirm your email address"
  end

  def magic_link
    assign :url, :expires_in, :request
    mail to: params[:to], subject: "Your sign-in link for #{app_name}"
  end

  def sign_in_code
    assign :code, :expires_in, :request
    mail to: params[:to], subject: "#{params[:code]} is your #{app_name} sign-in code"
  end

  def password_reset
    assign :name, :url, :expires_in
    mail to: params[:to], subject: "Reset your password"
  end

  def password_changed
    assign :name, :changed_at, :request, :reset_url
    mail to: params[:to], subject: "Your password was changed"
  end

  # Send to the old address
  def email_changed
    assign :name, :old_email, :new_email, :changed_at, :support_url
    mail to: params[:to], subject: "Your email address was changed"
  end

  def new_sign_in
    assign :name, :request, :review_url
    mail to: params[:to], subject: "New sign-in to your #{app_name} account"
  end

  def team_invite
    assign :inviter, :team, :role, :url, :expires_in
    mail to: params[:to], subject: "#{params[:inviter]} invited you to join #{params[:team]}"
  end

  def account_deleted
    assign :name, :restore_until, :restore_url
    mail to: params[:to], subject: "Your account will be deleted"
  end

  ## Billing

  def receipt
    assign :number, :paid_on, :payment_method, :items, :totals, :receipt_url
    mail to: params[:to], subject: "Your #{app_name} receipt #{params[:number]}"
  end

  def invoice
    assign :number, :due_on, :amount_due, :items, :totals, :pay_url
    mail to: params[:to], subject: "Invoice #{params[:number]} from #{app_name}"
  end

  def payment_failed
    assign :amount, :payment_method, :plan, :retry_on, :update_url
    mail to: params[:to], subject: "Your payment didn't go through"
  end

  def trial_ending
    assign :name, :ends_on, :days_left, :plan, :url
    mail to: params[:to], subject: "Your #{app_name} trial ends in #{params[:days_left]}"
  end

  def subscription_renewal
    assign :plan, :amount, :renews_on, :payment_method, :manage_url
    mail to: params[:to], subject: "Your #{app_name} plan renews on #{params[:renews_on]}"
  end

  def subscription_cancelled
    assign :plan, :access_until, :resubscribe_url
    mail to: params[:to], subject: "Your subscription is cancelled"
  end

  def refund
    assign :amount, :payment_method, :original_number, :refunded_on
    mail to: params[:to], subject: "Your refund of #{params[:amount]} is on its way"
  end

  ## Notifications

  def mention
    assign :author, :where, :comment, :url
    mail to: params[:to], subject: "#{params[:author]} mentioned you in #{params[:where]}"
  end

  def digest
    assign :period, :stats, :highlights, :url
    mail to: params[:to], subject: "Your week in #{app_name}"
  end

  def export_ready
    assign :file_name, :rows, :size, :url, :expires_in
    mail to: params[:to], subject: "Your export is ready"
  end

  def usage_limit
    assign :resource, :used, :limit, :plan, :upgrade_url
    mail to: params[:to], subject: "You're close to your #{params[:resource].to_s.downcase} limit"
  end

  ## Marketing

  def announcement
    assign :title, :intro, :image_url, :image_alt, :features, :url, :unsubscribe_url
    headers["List-Unsubscribe"] = "<#{params[:unsubscribe_url]}>" if params[:unsubscribe_url]
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click" if params[:unsubscribe_url]
    mail to: params[:to], subject: params[:subject] || params[:title]
  end

  # A blank starting point
  def minimal
    assign :preheader, :heading, :body, :action_label, :action_url
    mail to: params[:to], subject: params[:subject] || params[:heading]
  end

  private

  def assign(*keys)
    keys.each { |key| instance_variable_set("@#{key}", params[key]) }
  end

  def app_name
    Railsui::EmailTheme.current.company[:name].presence || Railsui.config.application_name
  end
end
