defmodule TodoApi.TasksTest do
  use TodoApi.DataCase, async: true

  alias TodoApi.Tasks

  import TodoApi.Fixtures

  setup do
    user = user_fixture()
    %{user: user}
  end

  describe "create_task/2" do
    test "creates a task with valid attributes", %{user: user} do
      assert {:ok, task} = Tasks.create_task(user.id, %{"title" => "My Task"})
      assert task.title == "My Task"
      assert task.user_id == user.id
      assert task.completed == false
      assert task.position > 0
    end

    test "creates tasks with incrementing positions", %{user: user} do
      {:ok, task1} = Tasks.create_task(user.id, %{"title" => "Task 1"})
      {:ok, task2} = Tasks.create_task(user.id, %{"title" => "Task 2"})
      {:ok, task3} = Tasks.create_task(user.id, %{"title" => "Task 3"})

      assert task1.position < task2.position
      assert task2.position < task3.position
    end

    test "requires a title", %{user: user} do
      assert {:error, changeset} = Tasks.create_task(user.id, %{})
      assert "can't be blank" in errors_on(changeset).title
    end

    test "sets description and completed", %{user: user} do
      attrs = %{"title" => "Task", "description" => "Details", "completed" => true}
      {:ok, task} = Tasks.create_task(user.id, attrs)
      assert task.description == "Details"
      assert task.completed == true
    end
  end

  describe "list_tasks/2" do
    test "returns empty list for user with no tasks", %{user: user} do
      result = Tasks.list_tasks(user.id)
      assert result.tasks == []
      assert result.total == 0
    end

    test "returns tasks ordered by position", %{user: user} do
      task_fixture(user, %{"title" => "Task A"})
      task_fixture(user, %{"title" => "Task B"})
      task_fixture(user, %{"title" => "Task C"})

      result = Tasks.list_tasks(user.id)
      assert length(result.tasks) == 3
      assert result.total == 3

      positions = Enum.map(result.tasks, & &1.position)
      assert positions == Enum.sort(positions)
    end

    test "paginates results", %{user: user} do
      for i <- 1..5, do: task_fixture(user, %{"title" => "Task #{i}"})

      page1 = Tasks.list_tasks(user.id, page: 1, page_size: 2)
      assert length(page1.tasks) == 2
      assert page1.total == 5
      assert page1.page == 1

      page2 = Tasks.list_tasks(user.id, page: 2, page_size: 2)
      assert length(page2.tasks) == 2
      assert page2.page == 2

      page3 = Tasks.list_tasks(user.id, page: 3, page_size: 2)
      assert length(page3.tasks) == 1
    end

    test "does not return tasks from other users", %{user: user} do
      other_user = user_fixture()
      task_fixture(user, %{"title" => "My Task"})
      task_fixture(other_user, %{"title" => "Their Task"})

      result = Tasks.list_tasks(user.id)
      assert length(result.tasks) == 1
      assert Enum.at(result.tasks, 0).title == "My Task"
    end
  end

  describe "get_task/2" do
    test "returns a task belonging to the user", %{user: user} do
      task = task_fixture(user)
      assert {:ok, fetched} = Tasks.get_task(user.id, task.id)
      assert fetched.id == task.id
    end

    test "returns error for non-existent task", %{user: user} do
      assert {:error, :not_found} = Tasks.get_task(user.id, 0)
    end

    test "returns error when accessing another user's task", %{user: user} do
      other_user = user_fixture()
      task = task_fixture(other_user)
      assert {:error, :not_found} = Tasks.get_task(user.id, task.id)
    end
  end

  describe "update_task/3" do
    test "updates task attributes", %{user: user} do
      task = task_fixture(user, %{"title" => "Original"})

      assert {:ok, updated} =
               Tasks.update_task(user.id, task.id, %{"title" => "Updated", "completed" => true})

      assert updated.title == "Updated"
      assert updated.completed == true
    end

    test "returns error for non-existent task", %{user: user} do
      assert {:error, :not_found} = Tasks.update_task(user.id, 0, %{"title" => "Nope"})
    end

    test "cannot update another user's task", %{user: user} do
      other_user = user_fixture()
      task = task_fixture(other_user)
      assert {:error, :not_found} = Tasks.update_task(user.id, task.id, %{"title" => "Hack"})
    end
  end

  describe "delete_task/2" do
    test "deletes a task", %{user: user} do
      task = task_fixture(user)
      assert {:ok, deleted} = Tasks.delete_task(user.id, task.id)
      assert deleted.id == task.id
      assert {:error, :not_found} = Tasks.get_task(user.id, task.id)
    end

    test "returns error for non-existent task", %{user: user} do
      assert {:error, :not_found} = Tasks.delete_task(user.id, 0)
    end

    test "cannot delete another user's task", %{user: user} do
      other_user = user_fixture()
      task = task_fixture(other_user)
      assert {:error, :not_found} = Tasks.delete_task(user.id, task.id)
    end
  end

  describe "reorder_task/3" do
    test "moves a task to the beginning", %{user: user} do
      t1 = task_fixture(user, %{"title" => "Task 1"})
      _t2 = task_fixture(user, %{"title" => "Task 2"})
      t3 = task_fixture(user, %{"title" => "Task 3"})

      assert {:ok, moved} = Tasks.reorder_task(user.id, t3.id, 0)
      assert moved.position < t1.position
    end

    test "moves a task to the end", %{user: user} do
      t1 = task_fixture(user, %{"title" => "Task 1"})
      _t2 = task_fixture(user, %{"title" => "Task 2"})
      t3 = task_fixture(user, %{"title" => "Task 3"})

      assert {:ok, moved} = Tasks.reorder_task(user.id, t1.id, 2)
      assert moved.position > t3.position
    end

    test "moves a task to the middle", %{user: user} do
      t1 = task_fixture(user, %{"title" => "Task 1"})
      _t2 = task_fixture(user, %{"title" => "Task 2"})
      t3 = task_fixture(user, %{"title" => "Task 3"})

      assert {:ok, moved} = Tasks.reorder_task(user.id, t3.id, 1)
      assert moved.position > t1.position

      result = Tasks.list_tasks(user.id)
      titles = Enum.map(result.tasks, & &1.title)
      assert Enum.at(titles, 1) == "Task 3"
    end

    test "handles moving a task more than 50 times", %{user: user} do
      t1 = task_fixture(user, %{"title" => "Task 1"})
      t2 = task_fixture(user, %{"title" => "Task 2"})
      _t3 = task_fixture(user, %{"title" => "Task 3"})

      for _ <- 1..60 do
        {:ok, _} = Tasks.reorder_task(user.id, t1.id, 2)
        {:ok, _} = Tasks.reorder_task(user.id, t1.id, 0)
      end

      result = Tasks.list_tasks(user.id)
      assert length(result.tasks) == 3

      positions = Enum.map(result.tasks, & &1.position)
      assert positions == Enum.uniq(positions)

      assert {:ok, _} = Tasks.get_task(user.id, t1.id)
      assert {:ok, _} = Tasks.get_task(user.id, t2.id)
    end

    test "handles moving more than one position away", %{user: user} do
      tasks = for i <- 1..10, do: task_fixture(user, %{"title" => "Task #{i}"})

      last_task = List.last(tasks)
      assert {:ok, moved} = Tasks.reorder_task(user.id, last_task.id, 0)

      result = Tasks.list_tasks(user.id)
      first = Enum.at(result.tasks, 0)
      assert first.id == moved.id
    end

    test "returns error for non-existent task", %{user: user} do
      assert {:error, :not_found} = Tasks.reorder_task(user.id, 0, 0)
    end

    test "cannot reorder another user's task", %{user: user} do
      other_user = user_fixture()
      task = task_fixture(other_user)
      assert {:error, :not_found} = Tasks.reorder_task(user.id, task.id, 0)
    end
  end
end
