# TODO API

JSON API for managing TODO tasks. Built with Phoenix, Ecto, and PostgreSQL.

## Setup

```bash
mix setup
mix phx.server
```

Requires PostgreSQL running locally.

## Auth

Register or log in to get a JWT token:

```
POST /api/register  {"username": "...", "password": "..."}
POST /api/login     {"username": "...", "password": "..."}
```

Pass the token as `Authorization: Bearer <token>` on all `/api/tasks` routes.

## Tasks

```
GET    /api/tasks            list (paginated, ?page=1&page_size=50)
POST   /api/tasks            create
GET    /api/tasks/:id        get
PUT    /api/tasks/:id        update
DELETE /api/tasks/:id        delete
PUT    /api/tasks/:id/reorder  move to position {"position": 0}
```

## API docs

Swagger UI at [localhost:4000/api/swaggerui](http://localhost:4000/api/swaggerui) when the server is running.

## Tests

```bash
mix test
```
