module ApplicationHelper
  WHATSAPP_NUMBER = "6281234567890"

  def whatsapp_url(message = "Halo Pempek Musi, saya mau pesan...")
    "https://wa.me/#{WHATSAPP_NUMBER}?text=#{ERB::Util.url_encode(message)}"
  end
end
