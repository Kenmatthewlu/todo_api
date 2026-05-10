defmodule TodoApi.Auth.Token do
  use Joken.Config

  @impl true
  def token_config do
    default_claims(default_exp: 86_400)
  end

  def generate_token(user) do
    claims = %{"user_id" => user.id, "username" => user.username}
    generate_and_sign(claims)
  end

  def verify_token(token) do
    case verify_and_validate(token) do
      {:ok, claims} -> {:ok, claims}
      {:error, reason} -> {:error, reason}
    end
  end
end
