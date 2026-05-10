defmodule TodoApiWeb.AuthControllerTest do
  use TodoApiWeb.ConnCase, async: true

  import TodoApi.Fixtures

  describe "POST /api/register" do
    test "registers a user with valid params", %{conn: conn} do
      attrs = valid_user_attrs()

      conn = post(conn, "/api/register", attrs)
      response = json_response(conn, 201)

      assert response["message"] == "User registered successfully"
      assert response["user"]["username"] == attrs["username"]
      assert is_binary(response["token"])
    end

    test "returns error for duplicate username", %{conn: conn} do
      attrs = valid_user_attrs()
      post(conn, "/api/register", attrs)

      conn = post(conn, "/api/register", attrs)
      response = json_response(conn, 422)

      assert response["errors"]["username"] == ["has already been taken"]
    end

    test "returns error for missing params", %{conn: conn} do
      conn = post(conn, "/api/register", %{})
      response = json_response(conn, 422)

      assert response["error"] == "Username and password are required"
    end

    test "returns error for short password", %{conn: conn} do
      attrs = valid_user_attrs(%{"password" => "short"})

      conn = post(conn, "/api/register", attrs)
      response = json_response(conn, 422)

      assert response["errors"]["password"] != nil
    end

    test "returns error for short username", %{conn: conn} do
      attrs = valid_user_attrs(%{"username" => "ab"})

      conn = post(conn, "/api/register", attrs)
      response = json_response(conn, 422)

      assert response["errors"]["username"] != nil
    end
  end

  describe "POST /api/login" do
    test "logs in with valid credentials", %{conn: conn} do
      attrs = valid_user_attrs()
      post(conn, "/api/register", attrs)

      conn =
        post(conn, "/api/login", %{
          "username" => attrs["username"],
          "password" => attrs["password"]
        })

      response = json_response(conn, 200)

      assert response["message"] == "Login successful"
      assert response["user"]["username"] == attrs["username"]
      assert is_binary(response["token"])
    end

    test "returns error for wrong password", %{conn: conn} do
      attrs = valid_user_attrs()
      post(conn, "/api/register", attrs)

      conn = post(conn, "/api/login", %{"username" => attrs["username"], "password" => "wrong"})
      response = json_response(conn, 401)

      assert response["error"] == "Invalid username or password"
    end

    test "returns error for non-existent user", %{conn: conn} do
      conn = post(conn, "/api/login", %{"username" => "ghost", "password" => "password123"})
      response = json_response(conn, 401)

      assert response["error"] == "Invalid username or password"
    end

    test "returns error for missing params", %{conn: conn} do
      conn = post(conn, "/api/login", %{})
      response = json_response(conn, 422)

      assert response["error"] == "Username and password are required"
    end
  end
end
