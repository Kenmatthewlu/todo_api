defmodule TodoApi.Demo do
  @moduledoc false

  import Ecto.Query

  alias TodoApi.Repo
  alias TodoApi.Accounts
  alias TodoApi.Tasks

  @default_count 1_000_000
  @batch_size 10_000

  def setup(task_count \\ @default_count) do
    IO.puts("Creating demo user...")

    {:ok, user} =
      Accounts.register_user(%{"username" => "demo_user", "password" => "demo_password"})

    IO.puts("Created user: #{user.username} (id: #{user.id})")

    IO.puts("\nInserting #{task_count} tasks...")
    start = System.monotonic_time(:millisecond)

    now = DateTime.utc_now() |> DateTime.truncate(:second)
    total_batches = div(task_count, @batch_size)

    for batch <- 0..(total_batches - 1) do
      offset = batch * @batch_size

      values =
        Enum.map(1..@batch_size, fn i ->
          index = offset + i
          position = index * 1_000_000.0

          "(#{user.id}, 'Task #{index}', 'Description for task #{index}', false, #{position}, '#{now}', '#{now}')"
        end)
        |> Enum.join(", ")

      Repo.query!(
        "INSERT INTO tasks (user_id, title, description, completed, position, inserted_at, updated_at) VALUES #{values}",
        [],
        timeout: :infinity
      )

      if rem(batch + 1, 10) == 0 do
        IO.puts("  #{(batch + 1) * @batch_size} / #{task_count} tasks inserted...")
      end
    end

    elapsed = System.monotonic_time(:millisecond) - start
    IO.puts("\nDone! Inserted #{task_count} tasks in #{elapsed}ms")

    IO.puts("\nDemo credentials:")
    IO.puts("  Username: demo_user")
    IO.puts("  Password: demo_password")

    {:ok, user}
  end

  def teardown do
    case Repo.one(from(u in TodoApi.Accounts.User, where: u.username == "demo_user")) do
      nil ->
        IO.puts("No demo user found.")

      user ->
        {count, _} =
          from(t in Tasks.Task, where: t.user_id == ^user.id)
          |> Repo.delete_all()

        Repo.delete(user)
        IO.puts("Deleted demo user and #{count} tasks.")
    end

    :ok
  end

  def benchmark do
    user = Repo.one(from(u in Accounts.User, where: u.username == "demo_user"))

    unless user do
      IO.puts("No demo user found. Run TodoApi.Demo.setup() first.")
      {:error, :no_demo_user}
    else
      total = Repo.one(from(t in Tasks.Task, where: t.user_id == ^user.id, select: count()))
      IO.puts("Benchmarking with #{total} tasks...\n")

      measure("List tasks (page 1)", fn ->
        Tasks.list_tasks(user.id, page: 1, page_size: 50)
      end)

      mid_page = div(total, 50) |> div(2)

      measure("List tasks (page #{mid_page})", fn ->
        Tasks.list_tasks(user.id, page: mid_page, page_size: 50)
      end)

      %{tasks: [task | _]} = Tasks.list_tasks(user.id, page: div(total, 100), page_size: 1)

      measure("Get single task", fn ->
        Tasks.get_task(user.id, task.id)
      end)

      measure("Create task", fn ->
        Tasks.create_task(user.id, %{"title" => "Benchmark task"})
      end)

      %{tasks: [first | _]} = Tasks.list_tasks(user.id, page: 1, page_size: 1)

      measure("Reorder (first → middle)", fn ->
        Tasks.reorder_task(user.id, first.id, div(total, 2))
      end)

      %{tasks: [last | _]} = Tasks.list_tasks(user.id, page: total, page_size: 1)

      measure("Reorder (last → first)", fn ->
        Tasks.reorder_task(user.id, last.id, 0)
      end)

      IO.puts("\nBenchmark complete.")
      :ok
    end
  end

  def measure(label, fun) do
    start = System.monotonic_time(:millisecond)
    fun.()
    elapsed = System.monotonic_time(:millisecond) - start
    IO.puts("  #{label}: #{elapsed}ms")
    elapsed
  end
end
