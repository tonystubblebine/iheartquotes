class HeartsController < ApplicationController

  def list
  end

  def new
    @fortune = Fortune.find(params[:id])
    heart = Heart.new
    heart.session_id = cookies[:_session_id]
    heart.ip_address = request.remote_ip
    heart.fortune = @fortune
    heart.save
    return render :partial => "fortune/show", :locals => {:fortune => @fortune, :hide_heartit => true}
  end
end
