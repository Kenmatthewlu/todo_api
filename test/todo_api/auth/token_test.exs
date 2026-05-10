defmodule TodoApi.Auth.TokenTest do
  use TodoApi.DataCase, async: true

  alias TodoApi.Auth.Token

  import TodoApi.Fixtures

  describe "generate_token/1" do
    test "generates a valid JWT token for a user" do
      user = user_fixture()
      assert {:ok, token, claims} = Token.generate_token(user)
      assert is_binary(token)
      assert claims["user_id"] == user.id
      assert claims["username"] == user.username
    end

    test "token contains expiration claim" do
      user = user_fixture()
      {:ok, _token, claims} = Token.generate_token(user)
      assert Map.has_key?(claims, "exp")
    end
  end

  describe "verify_token/1" do
    test "verifies a valid token" do
      user = user_fixture()
      {:ok, token, _claims} = Token.generate_token(user)

      assert {:ok, claims} = Token.verify_token(token)
      assert claims["user_id"] == user.id
      assert claims["username"] == user.username
    end

    test "rejects an invalid token" do
      assert {:error, _reason} = Token.verify_token("invalid.token.here")
    end

    test "rejects a tampered token" do
      user = user_fixture()
      {:ok, token, _claims} = Token.generate_token(user)

      # Tamper with the token by changing the last character
      tampered = String.slice(token, 0..-2//1) <> "X"
      assert {:error, _reason} = Token.verify_token(tampered)
    end
  end
end
