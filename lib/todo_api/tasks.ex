defmodule TodoApi.Tasks do
  import Ecto.Query

  alias TodoApi.Repo
  alias TodoApi.Tasks.Task

  @initial_gap 1_000_000.0
  @min_gap 1.0e-10

  def list_tasks(user_id, opts \\ []) do
    page = Keyword.get(opts, :page, 1)
    page_size = Keyword.get(opts, :page_size, 50)
    offset = (page - 1) * page_size

    tasks =
      from(t in Task,
        where: t.user_id == ^user_id,
        order_by: [asc: t.position],
        limit: ^page_size,
        offset: ^offset
      )
      |> Repo.all()

    total =
      from(t in Task, where: t.user_id == ^user_id, select: count(t.id))
      |> Repo.one()

    %{tasks: tasks, total: total, page: page, page_size: page_size}
  end

  def get_task(user_id, task_id) do
    case Repo.one(from t in Task, where: t.id == ^task_id and t.user_id == ^user_id) do
      nil -> {:error, :not_found}
      task -> {:ok, task}
    end
  end

  def create_task(user_id, attrs) do
    position = next_position(user_id)

    %Task{user_id: user_id, position: position}
    |> Task.changeset(attrs)
    |> Repo.insert()
  end

  def update_task(user_id, task_id, attrs) do
    with {:ok, task} <- get_task(user_id, task_id) do
      task
      |> Task.changeset(attrs)
      |> Repo.update()
    end
  end

  def delete_task(user_id, task_id) do
    with {:ok, task} <- get_task(user_id, task_id) do
      Repo.delete(task)
    end
  end

  def reorder_task(user_id, task_id, target_index)
      when is_integer(target_index) and target_index >= 0 do
    with {:ok, task} <- get_task(user_id, task_id) do
      other_count =
        from(t in Task, where: t.user_id == ^user_id and t.id != ^task.id, select: count(t.id))
        |> Repo.one()

      # clamp
      target_index = min(target_index, other_count)

      new_position = compute_new_position(user_id, task.id, target_index, other_count)

      task
      |> Ecto.Changeset.change(%{position: new_position})
      |> Repo.update()
      |> tap(fn
        {:ok, _} -> maybe_rebalance(user_id)
        _ -> :ok
      end)
    end
  end

  defp next_position(user_id) do
    max_pos =
      from(t in Task, where: t.user_id == ^user_id, select: max(t.position))
      |> Repo.one()

    case max_pos do
      nil -> @initial_gap
      pos -> pos + @initial_gap
    end
  end

  defp compute_new_position(user_id, task_id, target_index, other_count) do
    cond do
      other_count == 0 ->
        @initial_gap

      target_index == 0 ->
        # first
        first_pos = get_position_at(user_id, task_id, 0)
        first_pos / 2.0

      target_index >= other_count ->
        # lst
        last_pos = get_position_at(user_id, task_id, other_count - 1)
        last_pos + @initial_gap

      true ->
        # between
        prev_pos = get_position_at(user_id, task_id, target_index - 1)
        next_pos = get_position_at(user_id, task_id, target_index)
        (prev_pos + next_pos) / 2.0
    end
  end

  defp get_position_at(user_id, excluded_task_id, offset) do
    from(t in Task,
      where: t.user_id == ^user_id and t.id != ^excluded_task_id,
      order_by: [asc: t.position],
      select: t.position,
      limit: 1,
      offset: ^offset
    )
    |> Repo.one!()
  end

  defp maybe_rebalance(user_id) do
    tasks =
      from(t in Task,
        where: t.user_id == ^user_id,
        order_by: [asc: t.position],
        select: {t.id, t.position}
      )
      |> Repo.all()

    needs_rebalance? =
      tasks
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.any?(fn [{_id1, pos1}, {_id2, pos2}] -> abs(pos2 - pos1) < @min_gap end)

    if needs_rebalance? do
      rebalance(user_id, tasks)
    end
  end

  defp rebalance(user_id, tasks) do
    Repo.transaction(fn ->
      tasks
      |> Enum.with_index(1)
      |> Enum.each(fn {{id, _old_pos}, index} ->
        new_pos = index * @initial_gap

        from(t in Task, where: t.id == ^id and t.user_id == ^user_id)
        |> Repo.update_all(set: [position: new_pos])
      end)
    end)
  end
end
