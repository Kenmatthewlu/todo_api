defmodule TodoApiWeb.TaskControllerTest do
  use TodoApiWeb.ConnCase, async: true

  import TodoApi.Fixtures

  setup %{conn: conn} do
    user = user_fixture()
    token = auth_token(user)

    conn =
      conn
      |> put_req_header("authorization", "Bearer #{token}")
      |> put_req_header("content-type", "application/json")

    %{conn: conn, user: user}
  end

  describe "authentication" do
    test "rejects requests without token" do
      conn = build_conn()
      conn = get(conn, "/api/tasks")
      response = json_response(conn, 401)
      assert response["error"] =~ "Invalid or missing"
    end

    test "rejects requests with invalid token" do
      conn =
        build_conn()
        |> put_req_header("authorization", "Bearer invalid_token")

      conn = get(conn, "/api/tasks")
      response = json_response(conn, 401)
      assert response["error"] =~ "Invalid or missing"
    end
  end

  describe "GET /api/tasks" do
    test "returns empty list when no tasks", %{conn: conn} do
      conn = get(conn, "/api/tasks")
      response = json_response(conn, 200)

      assert response["tasks"] == []
      assert response["total"] == 0
    end

    test "returns user's tasks ordered by position", %{conn: conn, user: user} do
      task_fixture(user, %{"title" => "First"})
      task_fixture(user, %{"title" => "Second"})

      conn = get(conn, "/api/tasks")
      response = json_response(conn, 200)

      assert length(response["tasks"]) == 2
      assert response["total"] == 2
      titles = Enum.map(response["tasks"], & &1["title"])
      assert titles == ["First", "Second"]
    end

    test "does not return other users' tasks", %{conn: conn} do
      other_user = user_fixture()
      task_fixture(other_user, %{"title" => "Other's task"})

      conn = get(conn, "/api/tasks")
      response = json_response(conn, 200)

      assert response["tasks"] == []
      assert response["total"] == 0
    end

    test "supports pagination", %{conn: conn, user: user} do
      for x <- 1..5, do: task_fixture(user, %{"title" => "Task #{x}"})

      conn = get(conn, "/api/tasks", %{"page" => "1", "page_size" => "2"})
      response = json_response(conn, 200)

      assert length(response["tasks"]) == 2
      assert response["total"] == 5
      assert response["page"] == 1
      assert response["page_size"] == 2
    end
  end

  describe "GET /api/tasks/:id" do
    test "returns a specific task", %{conn: conn, user: user} do
      task = task_fixture(user, %{"title" => "Specific Task"})

      conn = get(conn, "/api/tasks/#{task.id}")
      response = json_response(conn, 200)

      assert response["task"]["id"] == task.id
      assert response["task"]["title"] == "Specific Task"
    end

    test "returns 404 for non-existent task", %{conn: conn} do
      conn = get(conn, "/api/tasks/0")
      assert json_response(conn, 404)["error"] == "Resource not found"
    end

    test "returns 404 for another user's task", %{conn: conn} do
      other_user = user_fixture()
      task = task_fixture(other_user)

      conn = get(conn, "/api/tasks/#{task.id}")
      assert json_response(conn, 404)["error"] == "Resource not found"
    end
  end

  describe "POST /api/tasks" do
    test "creates a task with valid params", %{conn: conn} do
      conn = post(conn, "/api/tasks", %{"title" => "New Task", "description" => "Details"})
      response = json_response(conn, 201)

      assert response["task"]["title"] == "New Task"
      assert response["task"]["description"] == "Details"
      assert response["task"]["completed"] == false
      assert response["task"]["position"] > 0
    end

    test "returns error without title", %{conn: conn} do
      conn = post(conn, "/api/tasks", %{})
      response = json_response(conn, 422)

      assert response["errors"]["title"] != nil
    end
  end

  describe "PUT /api/tasks/:id" do
    test "updates a task", %{conn: conn, user: user} do
      task = task_fixture(user, %{"title" => "Old Title"})

      conn = put(conn, "/api/tasks/#{task.id}", %{"title" => "New Title", "completed" => true})
      response = json_response(conn, 200)

      assert response["task"]["title"] == "New Title"
      assert response["task"]["completed"] == true
    end

    test "returns 404 for non-existent task", %{conn: conn} do
      conn = put(conn, "/api/tasks/0", %{"title" => "Nope"})
      assert json_response(conn, 404)["error"] == "Resource not found"
    end

    test "returns 404 for another user's task", %{conn: conn} do
      other_user = user_fixture()
      task = task_fixture(other_user)

      conn = put(conn, "/api/tasks/#{task.id}", %{"title" => "Hack"})
      assert json_response(conn, 404)["error"] == "Resource not found"
    end
  end

  describe "DELETE /api/tasks/:id" do
    test "deletes a task", %{conn: conn, user: user} do
      task = task_fixture(user)

      conn = delete(conn, "/api/tasks/#{task.id}")
      assert json_response(conn, 200)["message"] == "Task deleted successfully"

      conn =
        build_conn()
        |> put_req_header("authorization", Enum.at(get_req_header(conn, "authorization"), 0))
        |> get("/api/tasks/#{task.id}")

      assert json_response(conn, 404)
    end

    test "returns 404 for non-existent task", %{conn: conn} do
      conn = delete(conn, "/api/tasks/0")
      assert json_response(conn, 404)["error"] == "Resource not found"
    end

    test "returns 404 for another user's task", %{conn: conn} do
      other_user = user_fixture()
      task = task_fixture(other_user)

      conn = delete(conn, "/api/tasks/#{task.id}")
      assert json_response(conn, 404)["error"] == "Resource not found"
    end
  end

  describe "PUT /api/tasks/:id/reorder" do
    test "reorders a task to the beginning", %{conn: conn, user: user} do
      _t1 = task_fixture(user, %{"title" => "Task 1"})
      _t2 = task_fixture(user, %{"title" => "Task 2"})
      t3 = task_fixture(user, %{"title" => "Task 3"})

      conn = put(conn, "/api/tasks/#{t3.id}/reorder", %{"position" => 0})
      assert json_response(conn, 200)["task"]["id"] == t3.id

      conn =
        build_conn()
        |> put_req_header("authorization", Enum.at(get_req_header(conn, "authorization"), 0))
        |> get("/api/tasks")

      tasks = json_response(conn, 200)["tasks"]
      assert Enum.at(tasks, 0)["title"] == "Task 3"
    end

    test "reorders a task to the end", %{conn: conn, user: user} do
      t1 = task_fixture(user, %{"title" => "Task 1"})
      _t2 = task_fixture(user, %{"title" => "Task 2"})
      _t3 = task_fixture(user, %{"title" => "Task 3"})

      conn = put(conn, "/api/tasks/#{t1.id}/reorder", %{"position" => 2})
      assert json_response(conn, 200)["task"]["id"] == t1.id

      conn =
        build_conn()
        |> put_req_header("authorization", Enum.at(get_req_header(conn, "authorization"), 0))
        |> get("/api/tasks")

      tasks = json_response(conn, 200)["tasks"]
      assert List.last(tasks)["title"] == "Task 1"
    end

    test "returns error without position param", %{conn: conn, user: user} do
      task = task_fixture(user)

      conn = put(conn, "/api/tasks/#{task.id}/reorder", %{})
      assert json_response(conn, 422)["error"] =~ "Position"
    end

    test "returns 404 for non-existent task", %{conn: conn} do
      conn = put(conn, "/api/tasks/0/reorder", %{"position" => 0})
      assert json_response(conn, 404)["error"] == "Resource not found"
    end
  end
end
