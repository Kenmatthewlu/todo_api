defmodule TodoApiWeb.Router do
  use TodoApiWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug OpenApiSpex.Plug.PutApiSpec, module: TodoApiWeb.ApiSpec
  end

  pipeline :authenticated do
    plug TodoApiWeb.Plugs.AuthPlug
  end

  scope "/api" do
    pipe_through :api

    get "/openapi", OpenApiSpex.Plug.RenderSpec, []
    get "/swaggerui", OpenApiSpex.Plug.SwaggerUI, path: "/api/openapi"
  end

  scope "/api", TodoApiWeb do
    pipe_through :api

    post "/register", AuthController, :register
    post "/login", AuthController, :login
  end

  scope "/api", TodoApiWeb do
    pipe_through [:api, :authenticated]

    resources "/tasks", TaskController, only: [:index, :show, :create, :update, :delete]
    put "/tasks/:id/reorder", TaskController, :reorder
  end
end
