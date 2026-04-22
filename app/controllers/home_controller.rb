class HomeController < ApplicationController
  allow_unauthenticated_access only: :index
  layout false

  def index
  end
end
