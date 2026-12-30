class CredentialsController < ApplicationController
  def show
    cert = Certificate.find_by!(uuid: params[:uuid])
    credential = JSON.parse(cert.credential_json)
    proof = credential.delete('proof')
    expected = OpenSSL::HMAC.hexdigest('SHA256', ENV.fetch('CERTIFICATE_SIGNING_KEY'), credential.to_json)
    supplied = proof.is_a?(Hash) ? proof['value'].to_s : ''
    raise ActionController::NotFound unless supplied.present? && ActiveSupport::SecurityUtils.secure_compare(expected, supplied)
    credential['proof'] = proof
    render json: credential, content_type: 'application/json'
  end

  def badge
    event = CtfEvent.find_by!(slug: params[:slug])
    render json: { '@context' => 'https://w3id.org/openbadges/v2', id: "#{request.base_url}/badges/#{event.slug}.json", type: 'BadgeClass', name: "#{event.title} — Complete Solver", description: "Completed every required challenge in #{event.title}.", image: "#{ENV.fetch('PUBLIC_SITE_URL', 'https://www.sagarpanthi.com.np')}/badge-mark.svg", issuer: "#{request.base_url}/issuer.json" }
  end

  def issuer
    render json: {
      '@context' => 'https://w3id.org/openbadges/v2', id: "#{request.base_url}/issuer.json",
      type: 'Issuer', name: 'CTF-arisksec', url: ENV.fetch('PUBLIC_SITE_URL', 'https://www.sagarpanthi.com.np'),
      email: ENV.fetch('ISSUER_CONTACT_EMAIL', 'security@sagarpanthi.com.np')
    }
  end
end
