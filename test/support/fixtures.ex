defmodule TodoApi.Fixtures do
  alias TodoApi.Accounts
  alias TodoApi.Tasks

  def unique_username, do: "user_#{System.unique_integer([:positive])}"

  def valid_user_attrs(attrs \\ %{}) do
    Map.merge(
      %{
        "username" => unique_username(),
        "password" => "valid_password123"
      },
      attrs
    )
  end

  def user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> valid_user_attrs()
      |> Accounts.register_user()

    user
  end

  def task_fixture(user, attrs \\ %{}) do
    task_attrs =
      Map.merge(
        %{"title" => "Test Task #{System.unique_integer([:positive])}"},
        attrs
      )

    {:ok, task} = Tasks.create_task(user.id, task_attrs)
    task
  end

  def auth_token(user) do
    {:ok, token, _claims} = TodoApi.Auth.Token.generate_token(user)
    token
  end
end
