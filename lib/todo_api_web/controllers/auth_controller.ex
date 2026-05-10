defmodule TodoApiWeb.AuthController do
  use TodoApiWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias TodoApi.Accounts
  alias TodoApi.Auth.Token
  alias TodoApiWeb.Schemas

  action_fallback TodoApiWeb.FallbackController

  operation(:register,
    summary: "Register a new user",
    request_body: {"Registration params", "application/json", Schemas.AuthRequest},
    responses: [
      created: {"User registered", "application/json", Schemas.AuthResponse},
      unprocessable_entity:
        {"Validation error", "application/json", Schemas.ValidationErrorResponse}
    ]
  )

  def register(conn, %{"username" => _username, "password" => _password} = params) do
    case Accounts.register_user(params) do
      {:ok, user} ->
        {:ok, token, _claims} = Token.generate_token(user)

        conn
        |> put_status(:created)
        |> json(%{
          message: "User registered successfully",
          user: %{id: user.id, username: user.username},
          token: token
        })

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  def register(conn, _params) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "Username and password are required"})
  end

  operation(:login,
    summary: "Log in with credentials",
    request_body: {"Login params", "application/json", Schemas.AuthRequest},
    responses: [
      ok: {"Login successful", "application/json", Schemas.AuthResponse},
      unauthorized: {"Invalid credentials", "application/json", Schemas.ErrorResponse}
    ]
  )

  def login(conn, %{"username" => username, "password" => password}) do
    case Accounts.authenticate_user(username, password) do
      {:ok, user} ->
        {:ok, token, _claims} = Token.generate_token(user)

        conn
        |> put_status(:ok)
        |> json(%{
          message: "Login successful",
          user: %{id: user.id, username: user.username},
          token: token
        })

      {:error, :invalid_credentials} ->
        {:error, :invalid_credentials}
    end
  end

  def login(conn, _params) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "Username and password are required"})
  end
end
