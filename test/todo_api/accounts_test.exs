defmodule TodoApi.AccountsTest do
  use TodoApi.DataCase, async: true

  alias TodoApi.Accounts

  import TodoApi.Fixtures

  describe "register_user/1" do
    test "creates a user with valid attributes" do
      attrs = valid_user_attrs()
      assert {:ok, user} = Accounts.register_user(attrs)
      assert user.username == attrs["username"]
      assert user.password_hash != nil
    end

    test "hashes the password" do
      attrs = valid_user_attrs()
      {:ok, user} = Accounts.register_user(attrs)
      assert Bcrypt.verify_pass(attrs["password"], user.password_hash)
    end

    test "rejects duplicate usernames" do
      attrs = valid_user_attrs()
      {:ok, _user} = Accounts.register_user(attrs)
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert "has already been taken" in errors_on(changeset).username
    end

    test "requires username" do
      assert {:error, changeset} = Accounts.register_user(%{"password" => "password123"})
      assert %{username: ["can't be blank"]} = errors_on(changeset)
    end

    test "requires password" do
      assert {:error, changeset} = Accounts.register_user(%{"username" => "someuser"})
      assert %{password: ["can't be blank"]} = errors_on(changeset)
    end

    test "rejects short username" do
      attrs = valid_user_attrs(%{"username" => "ab"})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert "should be at least 3 character(s)" in errors_on(changeset).username
    end

    test "rejects short password" do
      attrs = valid_user_attrs(%{"password" => "short"})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert "should be at least 6 character(s)" in errors_on(changeset).password
    end
  end

  describe "authenticate_user/2" do
    test "returns user with valid credentials" do
      attrs = valid_user_attrs()
      {:ok, user} = Accounts.register_user(attrs)

      assert {:ok, authenticated} =
               Accounts.authenticate_user(attrs["username"], attrs["password"])

      assert authenticated.id == user.id
    end

    test "returns error with wrong password" do
      attrs = valid_user_attrs()
      {:ok, _user} = Accounts.register_user(attrs)

      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user(attrs["username"], "wrongpassword")
    end

    test "returns error with non-existent username" do
      assert {:error, :invalid_credentials} =
               Accounts.authenticate_user("nonexistent", "password123")
    end
  end

  describe "get_user!/1" do
    test "returns a user by id" do
      user = user_fixture()
      fetched = Accounts.get_user!(user.id)
      assert fetched.id == user.id
      assert fetched.username == user.username
    end

    test "raises on non-existent id" do
      assert_raise Ecto.NoResultsError, fn ->
        Accounts.get_user!(0)
      end
    end
  end
end
