defmodule TodoApiWeb.Plugs.AuthPlug do
  import Plug.Conn
  import Phoenix.Controller

  alias TodoApi.Auth.Token

  def init(opts), do: opts

  def call(conn, _opts) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, claims} <- Token.verify_token(token) do
      conn
      |> assign(:current_user_id, claims["user_id"])
      |> assign(:current_username, claims["username"])
    else
      _ ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "Invalid or missing authentication token"})
        |> halt()
    end
  end
end
