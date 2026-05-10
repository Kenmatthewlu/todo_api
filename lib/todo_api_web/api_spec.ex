defmodule TodoApiWeb.ApiSpec do
  alias OpenApiSpex.{Info, OpenApi, Paths, SecurityScheme, Components}
  alias TodoApiWeb.{Endpoint, Router}

  @behaviour OpenApi

  @impl OpenApi
  def spec do
    %OpenApi{
      info: %Info{
        title: "TODO API",
        version: "1.0.0",
        description: "A TODO list API with user authentication and task management"
      },
      servers: [OpenApiSpex.Server.from_endpoint(Endpoint)],
      paths: Paths.from_router(Router),
      components: %Components{
        securitySchemes: %{
          "bearer" => %SecurityScheme{
            type: "http",
            scheme: "bearer",
            bearerFormat: "JWT"
          }
        }
      }
    }
    |> OpenApiSpex.resolve_schema_modules()
  end
end
