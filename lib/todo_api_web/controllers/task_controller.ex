defmodule TodoApiWeb.TaskController do
  use TodoApiWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias TodoApi.Tasks
  alias TodoApiWeb.Schemas

  action_fallback TodoApiWeb.FallbackController

  operation(:index,
    summary: "List tasks",
    parameters: [
      page: [in: :query, type: :integer, description: "Page number (default: 1)"],
      page_size: [in: :query, type: :integer, description: "Items per page (default: 50)"]
    ],
    security: [%{"bearer" => []}],
    responses: [
      ok: {"Task list", "application/json", Schemas.TaskListResponse}
    ]
  )

  def index(conn, params) do
    page = parse_int(params["page"], 1)
    page_size = parse_int(params["page_size"], 50)

    result = Tasks.list_tasks(conn.assigns.current_user_id, page: page, page_size: page_size)

    conn
    |> put_status(:ok)
    |> json(%{
      tasks: Enum.map(result.tasks, &task_to_json/1),
      total: result.total,
      page: result.page,
      page_size: result.page_size
    })
  end

  operation(:show,
    summary: "Get a task",
    parameters: [
      id: [in: :path, type: :integer, description: "Task ID", required: true]
    ],
    security: [%{"bearer" => []}],
    responses: [
      ok: {"Task details", "application/json", Schemas.TaskSingleResponse},
      not_found: {"Not found", "application/json", Schemas.ErrorResponse}
    ]
  )

  def show(conn, %{"id" => id}) do
    case Tasks.get_task(conn.assigns.current_user_id, id) do
      {:ok, task} ->
        conn
        |> put_status(:ok)
        |> json(%{task: task_to_json(task)})

      {:error, :not_found} ->
        {:error, :not_found}
    end
  end

  operation(:create,
    summary: "Create a task",
    request_body: {"Task params", "application/json", Schemas.TaskCreateRequest},
    security: [%{"bearer" => []}],
    responses: [
      created: {"Task created", "application/json", Schemas.TaskSingleResponse},
      unprocessable_entity:
        {"Validation error", "application/json", Schemas.ValidationErrorResponse}
    ]
  )

  def create(conn, params) do
    case Tasks.create_task(conn.assigns.current_user_id, params) do
      {:ok, task} ->
        conn
        |> put_status(:created)
        |> json(%{task: task_to_json(task)})

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  operation(:update,
    summary: "Update a task",
    parameters: [
      id: [in: :path, type: :integer, description: "Task ID", required: true]
    ],
    request_body: {"Task params", "application/json", Schemas.TaskUpdateRequest},
    security: [%{"bearer" => []}],
    responses: [
      ok: {"Task updated", "application/json", Schemas.TaskSingleResponse},
      not_found: {"Not found", "application/json", Schemas.ErrorResponse},
      unprocessable_entity:
        {"Validation error", "application/json", Schemas.ValidationErrorResponse}
    ]
  )

  def update(conn, %{"id" => id} = params) do
    case Tasks.update_task(conn.assigns.current_user_id, id, params) do
      {:ok, task} ->
        conn
        |> put_status(:ok)
        |> json(%{task: task_to_json(task)})

      {:error, :not_found} ->
        {:error, :not_found}

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  operation(:delete,
    summary: "Delete a task",
    parameters: [
      id: [in: :path, type: :integer, description: "Task ID", required: true]
    ],
    security: [%{"bearer" => []}],
    responses: [
      ok: {"Task deleted", "application/json", Schemas.MessageResponse},
      not_found: {"Not found", "application/json", Schemas.ErrorResponse}
    ]
  )

  def delete(conn, %{"id" => id}) do
    case Tasks.delete_task(conn.assigns.current_user_id, id) do
      {:ok, _task} ->
        conn
        |> put_status(:ok)
        |> json(%{message: "Task deleted successfully"})

      {:error, :not_found} ->
        {:error, :not_found}
    end
  end

  operation(:reorder,
    summary: "Reorder a task",
    parameters: [
      id: [in: :path, type: :integer, description: "Task ID", required: true]
    ],
    request_body: {"Reorder params", "application/json", Schemas.ReorderRequest},
    security: [%{"bearer" => []}],
    responses: [
      ok: {"Task reordered", "application/json", Schemas.TaskSingleResponse},
      not_found: {"Not found", "application/json", Schemas.ErrorResponse},
      unprocessable_entity: {"Invalid position", "application/json", Schemas.ErrorResponse}
    ]
  )

  def reorder(conn, %{"id" => id, "position" => position}) when is_integer(position) do
    case Tasks.reorder_task(conn.assigns.current_user_id, id, position) do
      {:ok, task} ->
        conn
        |> put_status(:ok)
        |> json(%{task: task_to_json(task)})

      {:error, :not_found} ->
        {:error, :not_found}
    end
  end

  def reorder(conn, %{"id" => _id, "position" => position}) when is_binary(position) do
    case Integer.parse(position) do
      {int_pos, ""} ->
        reorder(conn, Map.put(conn.params, "position", int_pos))

      _ ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "Position must be a non-negative integer"})
    end
  end

  def reorder(conn, _params) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "Position parameter is required and must be a non-negative integer"})
  end

  defp task_to_json(task) do
    %{
      id: task.id,
      title: task.title,
      description: task.description,
      completed: task.completed,
      position: task.position,
      inserted_at: task.inserted_at,
      updated_at: task.updated_at
    }
  end

  defp parse_int(nil, default), do: default

  defp parse_int(val, default) when is_binary(val) do
    case Integer.parse(val) do
      {int, ""} when int > 0 -> int
      _ -> default
    end
  end

  defp parse_int(val, _default) when is_integer(val) and val > 0, do: val
  defp parse_int(_val, default), do: default
end
