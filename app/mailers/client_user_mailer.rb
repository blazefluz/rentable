class ClientUserMailer < ApplicationMailer
  def confirmation_email(client_user)
    @client_user = client_user
    @confirmation_url = "#{portal_url(client_user)}/confirm?token=#{client_user.confirmation_token}"
    mail(to: client_user.email, subject: 'Confirm your portal account')
  end

  def password_reset_email(client_user)
    @client_user = client_user
    @reset_url = "#{portal_url(client_user)}/reset-password?token=#{client_user.password_reset_token}"
    mail(to: client_user.email, subject: 'Reset your password')
  end

  private

  def portal_url(client_user)
    company = client_user.client.company
    if company.respond_to?(:portal_url) && company.portal_url.present?
      company.portal_url
    else
      "https://#{company.subdomain}.rentbooq.com/portal"
    end
  end
end
