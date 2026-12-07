class PasskeysController < Devise::PasskeysController
  def new
    redirect_to settings_path
  end

  private

  def after_update_path
    settings_path
  end
end
