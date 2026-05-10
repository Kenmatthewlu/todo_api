defmodule TodoApiWeb.Schemas do
  alias OpenApiSpex.Schema

  defmodule UserResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "User",
      type: :object,
      properties: %{
        id: %Schema{type: :integer, description: "User ID"},
        username: %Schema{type: :string, description: "Username"}
      },
      required: [:id, :username],
      example: %{id: 1, username: "johndoe"}
    })
  end

  defmodule AuthRequest do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "AuthRequest",
      type: :object,
      properties: %{
        username: %Schema{type: :string, minLength: 3, maxLength: 100, description: "Username"},
        password: %Schema{type: :string, minLength: 6, maxLength: 100, description: "Password"}
      },
      required: [:username, :password],
      example: %{username: "johndoe", password: "secret123"}
    })
  end

  defmodule AuthResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "AuthResponse",
      type: :object,
      properties: %{
        message: %Schema{type: :string, description: "Success message"},
        user: UserResponse,
        token: %Schema{type: :string, description: "JWT authentication token"}
      },
      required: [:message, :user, :token],
      example: %{
        message: "Login successful",
        user: %{id: 1, username: "johndoe"},
        token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
      }
    })
  end

  defmodule TaskResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "Task",
      type: :object,
      properties: %{
        id: %Schema{type: :integer, description: "Task ID"},
        title: %Schema{type: :string, description: "Task title"},
        description: %Schema{type: :string, nullable: true, description: "Task description"},
        completed: %Schema{type: :boolean, description: "Completion status"},
        position: %Schema{type: :number, format: :float, description: "Sort position"},
        inserted_at: %Schema{
          type: :string,
          format: :"date-time",
          description: "Creation timestamp"
        },
        updated_at: %Schema{
          type: :string,
          format: :"date-time",
          description: "Last update timestamp"
        }
      },
      required: [:id, :title, :completed, :position, :inserted_at, :updated_at],
      example: %{
        id: 1,
        title: "Buy groceries",
        description: "Milk, eggs, bread",
        completed: false,
        position: 1_000_000.0,
        inserted_at: "2026-05-06T13:09:46Z",
        updated_at: "2026-05-06T13:09:46Z"
      }
    })
  end

  defmodule TaskCreateRequest do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "TaskCreateRequest",
      type: :object,
      properties: %{
        title: %Schema{type: :string, minLength: 1, maxLength: 500, description: "Task title"},
        description: %Schema{
          type: :string,
          maxLength: 5000,
          nullable: true,
          description: "Task description"
        },
        completed: %Schema{type: :boolean, default: false, description: "Completion status"}
      },
      required: [:title],
      example: %{title: "Buy groceries", description: "Milk, eggs, bread"}
    })
  end

  defmodule TaskUpdateRequest do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "TaskUpdateRequest",
      type: :object,
      properties: %{
        title: %Schema{type: :string, minLength: 1, maxLength: 500, description: "Task title"},
        description: %Schema{
          type: :string,
          maxLength: 5000,
          nullable: true,
          description: "Task description"
        },
        completed: %Schema{type: :boolean, description: "Completion status"}
      },
      example: %{title: "Buy groceries", completed: true}
    })
  end

  defmodule TaskListResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "TaskListResponse",
      type: :object,
      properties: %{
        tasks: %Schema{type: :array, items: TaskResponse, description: "List of tasks"},
        total: %Schema{type: :integer, description: "Total number of tasks"},
        page: %Schema{type: :integer, description: "Current page"},
        page_size: %Schema{type: :integer, description: "Items per page"}
      },
      required: [:tasks, :total, :page, :page_size],
      example: %{tasks: [], total: 0, page: 1, page_size: 50}
    })
  end

  defmodule TaskSingleResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "TaskSingleResponse",
      type: :object,
      properties: %{
        task: TaskResponse
      },
      required: [:task]
    })
  end

  defmodule ReorderRequest do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "ReorderRequest",
      type: :object,
      properties: %{
        position: %Schema{type: :integer, minimum: 0}
      },
      required: [:position]
    })
  end

  defmodule ErrorResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "ErrorResponse",
      type: :object,
      properties: %{
        error: %Schema{type: :string}
      },
      required: [:error]
    })
  end

  defmodule ValidationErrorResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "ValidationErrorResponse",
      type: :object,
      properties: %{
        errors: %Schema{
          type: :object,
          additionalProperties: %Schema{type: :array, items: %Schema{type: :string}}
        }
      },
      required: [:errors]
    })
  end

  defmodule MessageResponse do
    require OpenApiSpex

    OpenApiSpex.schema(%{
      title: "MessageResponse",
      type: :object,
      properties: %{
        message: %Schema{type: :string}
      },
      required: [:message]
    })
  end
end
