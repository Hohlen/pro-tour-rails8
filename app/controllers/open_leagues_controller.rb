# Leagues accepting new players, for people who've been sent the link -- nothing on the site links here.
class OpenLeaguesController < ApplicationController
  def index
    @order = LeagueDirectory::ORDERS.find { |order| order.to_s == params[:sort] } || :default
    @leagues = LeagueDirectory.load.accepting_new_players.leagues(@order)
  end
end
