---
description: Backend development standards, best practices, and conventions for a FastAPI application, including layered architecture, SOLID principles, async SQLAlchemy 2.0 and Pydantic v2 patterns, API design, dependency injection, security, and testing practices
globs: ["**/*.py", "alembic/**/*", "alembic.ini", "pytest.ini", "pyproject.toml", "requirements*.txt", "Dockerfile"]
alwaysApply: true
---

# Backend Project Standards and Best Practices

## Table of Contents

- [Overview](#overview)
- [Technology Stack](#technology-stack)
  - [Core Technologies](#core-technologies)
  - [Database & ORM](#database--orm)
  - [Testing Framework](#testing-framework)
  - [Development Tools](#development-tools)
- [Architecture Overview](#architecture-overview)
  - [Layered Architecture](#layered-architecture)
  - [Project Structure](#project-structure)
- [Layered Architecture Principles](#layered-architecture-principles)
  - [Models Layer](#models-layer)
  - [Schemas Layer](#schemas-layer)
  - [Services Layer](#services-layer)
  - [Repository Pattern](#repository-pattern)
  - [Routers Layer](#routers-layer)
  - [Core Layer](#core-layer)
- [SOLID and DRY Principles](#solid-and-dry-principles)
  - [Single Responsibility Principle (SRP)](#single-responsibility-principle-srp)
  - [Open/Closed Principle (OCP)](#openclosed-principle-ocp)
  - [Liskov Substitution Principle (LSP)](#liskov-substitution-principle-lsp)
  - [Interface Segregation Principle (ISP)](#interface-segregation-principle-isp)
  - [Dependency Inversion Principle (DIP)](#dependency-inversion-principle-dip)
  - [DRY (Don't Repeat Yourself)](#dry-dont-repeat-yourself)
- [Coding Standards](#coding-standards)
  - [Language and Naming Conventions](#language-and-naming-conventions)
  - [Python Typing](#python-typing)
  - [Error Handling](#error-handling)
  - [Validation Patterns](#validation-patterns)
  - [Logging Standards](#logging-standards)
- [API Design Standards](#api-design-standards)
  - [REST Endpoints](#rest-endpoints)
  - [Request/Response Patterns](#requestresponse-patterns)
  - [Error Response Format](#error-response-format)
  - [CORS Configuration](#cors-configuration)
- [Dependency Injection](#dependency-injection)
- [Database Patterns](#database-patterns)
  - [SQLAlchemy Models](#sqlalchemy-models)
  - [Migrations (Alembic)](#migrations-alembic)
  - [Repository Pattern](#repository-pattern-1)
- [Testing Standards](#testing-standards)
- [Performance Best Practices](#performance-best-practices)
- [Security Best Practices](#security-best-practices)
- [Development Workflow](#development-workflow)
- [Containerized Deployment](#containerized-deployment)

---

## Overview

This document outlines the best practices, conventions, and standards for the backend application. The backend is a **FastAPI** service that follows a pragmatic **layered architecture** (core / models / schemas / services / routers), organized by domain subpackages to ensure code consistency, maintainability, and scalability.

The architecture favors clear separation of concerns over tactical Domain-Driven Design ceremony: models hold data, services hold business logic, routers stay thin, and the core layer provides cross-cutting infrastructure. This is the idiom FastAPI + SQLAlchemy naturally produce, it scales by adding domain modules, and it keeps a low learning curve for reuse across projects. Introduce heavier patterns (tactical DDD, CQRS, event sourcing) only when a genuinely rich domain justifies them.

## Technology Stack

### Core Technologies
- **Python**: 3.11+ (modern type hints, `X | None` unions, builtin generics)
- **FastAPI**: Async web framework with automatic OpenAPI generation
- **Uvicorn**: ASGI server (with Gunicorn workers in production)
- **Pydantic v2**: Data validation and serialization
- **pydantic-settings**: Environment-driven configuration

### Database & ORM
- **PostgreSQL**: Relational database
- **SQLAlchemy 2.0 (async)**: ORM with the typed `Mapped` / `mapped_column` style
- **asyncpg**: Async driver used at runtime
- **psycopg2-binary**: Sync driver used by Alembic
- **Alembic**: Database migration tool

### Testing Framework
- **pytest** + **pytest-asyncio**: Test framework with async support (`asyncio_mode = auto`)
- **httpx `AsyncClient`** + `ASGITransport`: In-process endpoint tests
- **Coverage Threshold**: 90% target for branches, functions, lines, and statements (requires `pytest-cov` — see [Development Workflow](#development-workflow))
- **Test Location**: `tests/` directory, `test_*.py` files

### Development Tools
- **ruff**: Linting + import sorting (recommended)
- **black**: Formatting (recommended)
- **mypy**: Static type checking (recommended)
- **Docker**: Containerized local and production runtime

> Recommendation: `ruff`, `black`, `mypy`, and `pytest-cov` are strongly recommended even if not yet configured in a given project — add them via `pyproject.toml`.

## Architecture Overview

### Layered Architecture

The backend follows a layered architecture where each layer has a single responsibility and depends only on the layers below it. Each layer is split into **domain subpackages** (e.g. `users/`, `organization/`, `documents/`) rather than flat files, so features scale by adding modules.

**Routers Layer** (`routers/`)
- Thin HTTP handlers: parse input → call a service → return
- Define `APIRouter(prefix=..., tags=[...])`, set `response_model` and explicit status codes
- No business logic; no direct ORM access

**Services Layer** (`services/`)
- `XxxService` classes holding business logic and orchestration
- Own persistence via the session / repository and raise domain errors
- The only layer that talks to the ORM

**Schemas Layer** (`schemas/`)
- Pydantic v2 request/response DTOs (`XxxCreate`, `XxxUpdate`, `XxxResponse`, `*Params`)
- Shape/format validation; the API contract

**Models Layer** (`models/`)
- SQLAlchemy 2.0 ORM models (data only, no HTTP concerns)

**Core Layer** (`core/`)
- Cross-cutting infrastructure: config, database engine/session, security, shared dependencies, external clients. No business logic.

### Project Structure

```
app/                        # or api/ — the importable package
├── main.py                 # FastAPI() app, include_router calls, exception handlers, lifespan
├── config.py               # pydantic-settings Settings singleton
├── core/                   # cross-cutting infrastructure (no business logic)
│   ├── database.py         # async engine, Base, get_db dependency
│   ├── security.py         # password hashing, JWT, auth dependencies
│   └── ...                 # encryption, external clients, etc.
├── models/                 # SQLAlchemy ORM, grouped by domain
│   ├── __init__.py         # imports ALL models (Alembic discovery)
│   └── users/ organization/ ...
├── schemas/                # Pydantic v2 models, same domain subfolders
│   └── users/ organization/ ...
├── services/               # business logic, grouped by domain
│   ├── crud/base.py        # generic BaseRepository[T]
│   ├── shared/deps.py      # dependency-group classes (CommonDeps, AdminDeps, ...)
│   └── users/ organization/ ...
└── routers/                # thin HTTP layer, grouped by domain
    └── users/ organization/ ...
alembic/
├── env.py                  # sync-mode migrations, imports models metadata
└── versions/               # migration files
tests/                      # pytest suite
pytest.ini
pyproject.toml              # deps + tooling config (ruff/black/mypy)
Dockerfile
```

## Layered Architecture Principles

### Models Layer

Models are SQLAlchemy 2.0 ORM classes that represent database tables. They hold data and structure only — no persistence methods, no HTTP concerns.

```python
from sqlalchemy import String, Integer, ForeignKey
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.core.database import Base


class User(Base):
    __tablename__ = "users"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    first_name: Mapped[str] = mapped_column(String(120), nullable=False)
    last_name: Mapped[str] = mapped_column(String(120), nullable=False)
    email: Mapped[str] = mapped_column(String(255), unique=True, index=True, nullable=False)
    company_id: Mapped[int | None] = mapped_column(
        ForeignKey("companies.id", ondelete="CASCADE"), index=True
    )

    addresses: Mapped[list["Address"]] = relationship(
        back_populates="user", cascade="all, delete-orphan"
    )
```

**Standards:**
- Singular PascalCase class names; plural snake_case `__tablename__`.
- Use `Mapped[...]` + `mapped_column(...)`; nullable columns use `X | None`.
- Define FKs with `ondelete`, add `index=True` where queried, and set explicit constraints so Alembic diffs are deterministic.
- Export every model from `models/__init__.py` so Alembic autogenerate discovers all tables.
- Never put persistence logic (a `save()` method) or request/response handling in a model.

### Schemas Layer

Schemas are Pydantic v2 models defining the API contract. Separate input and output models so server-controlled fields never leak.

```python
from datetime import datetime
from pydantic import BaseModel, EmailStr, ConfigDict, field_validator


class UserBase(BaseModel):
    first_name: str
    last_name: str
    email: EmailStr


class UserCreate(UserBase):
    """Input-only fields for creation."""


class UserResponse(UserBase):
    id: int
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)  # read directly from ORM objects

    @field_validator("email", mode="before")
    @classmethod
    def normalize_email(cls, v: str) -> str:
        return v.strip().lower() if isinstance(v, str) else v
```

**Standards:**
- Naming: `XxxCreate`, `XxxUpdate`, `XxxResponse`, `XxxListResponse`, `XxxDelete`, and `*Params` for grouped query parameters.
- Use `ConfigDict(from_attributes=True)` on response schemas (Pydantic v2's replacement for v1 `orm_mode`).
- Use Pydantic v2 APIs: `field_validator`, `model_validator`, `mode="before"`, `@classmethod`.
- Shape/format validation lives here; business rules live in services.

### Services Layer

Services hold business logic. One `XxxService` class per domain, constructed with the request's session.

```python
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.users import User
from app.services.crud.shared.exceptions import NotFoundError, ConflictError


class UserService:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db

    async def get(self, user_id: int) -> User:
        user = await self.db.get(User, user_id)
        if user is None:
            raise NotFoundError("User not found")
        return user

    async def create(self, data: UserCreate) -> User:
        existing = await self.db.scalar(
            select(User).where(User.email == data.email)
        )
        if existing is not None:
            raise ConflictError("A user with this email already exists")

        user = User(**data.model_dump())
        self.db.add(user)
        await self.db.flush()   # assign PK; the caller/boundary commits
        return user
```

**Standards:**
- Take `db: AsyncSession` in `__init__`; services are the only layer touching the ORM.
- Raise domain exceptions (see [Error Handling](#error-handling)) — never `HTTPException` from inside business logic.
- Use `flush()` inside services; `commit()` happens at the boundary (the `get_db` dependency or an explicit commit point), so a request is one transaction.
- One responsibility per method.

### Repository Pattern

Boilerplate CRUD lives in a generic repository base so services stay focused on business rules.

```python
from typing import Generic, TypeVar
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import Base

T = TypeVar("T", bound=Base)


class BaseRepository(Generic[T]):
    def __init__(self, model: type[T], db: AsyncSession) -> None:
        self.model = model
        self.db = db

    async def get_by_id(self, id_: int) -> T | None:
        return await self.db.get(self.model, id_)

    async def list_all(self) -> list[T]:
        return list(await self.db.scalars(select(self.model)))

    async def create(self, obj: T) -> T:
        self.db.add(obj)
        await self.db.flush()   # not commit — the boundary commits
        return obj

    async def count(self) -> int:
        return await self.db.scalar(select(func.count()).select_from(self.model)) or 0
```

**Standards:** the repository handles generic CRUD (`get_by_id`, `list_all`, `create`, `update`, `delete`, `exists`, `count`); domain-specific queries live in the service. `commit()` is the caller's responsibility, never the repository's.

### Routers Layer

Routers are thin: parse input, delegate to a service, return.

```python
from typing import Annotated
from fastapi import APIRouter, Depends, status
from app.schemas.users import UserCreate, UserResponse
from app.services.users.user_service import UserService
from app.services.shared.deps import CommonDeps

router = APIRouter(prefix="/users", tags=["users"])


@router.get("", response_model=list[UserResponse])
async def list_users(deps: Annotated[CommonDeps, Depends()]):
    return await UserService(deps.db).list()


@router.post("", response_model=UserResponse, status_code=status.HTTP_201_CREATED)
async def create_user(body: UserCreate, deps: Annotated[CommonDeps, Depends()]):
    return await UserService(deps.db).create(body)
```

**Standards:**
- `router = APIRouter(prefix=..., tags=[...])`; set cross-cutting config at the router level, not per-endpoint.
- Always set `response_model=` and an explicit `status_code` (`status.HTTP_201_CREATED`, `status.HTTP_204_NO_CONTENT`).
- No business logic and no ORM access in handlers.
- Register routers in `main.py` via `app.include_router(...)` with a consistent prefix.

### Core Layer

The core layer provides plumbing consumed by every other layer and must stay free of business logic: config (`pydantic-settings` `Settings`), the async engine / session factory and `get_db`, security (hashing, JWT, auth dependencies), and shared external clients. When an LLM/Anthropic or other external client exists, always go through the project's shared singleton rather than instantiating it ad hoc, respecting its streaming, timeout, and caching conventions.

## SOLID and DRY Principles

SOLID principles help create understandable, flexible, and maintainable systems. In a layered FastAPI service they map naturally onto the layer boundaries.

#### Single Responsibility Principle (SRP)

Each module/class has one reason to change.

**Before:**
```python
# A router handler doing validation, business logic, and persistence at once
@router.post("/users")
async def create_user(body: dict, db: AsyncSession = Depends(get_db)):
    if "@" not in body["email"]:
        raise HTTPException(400, "Invalid email")
    user = User(**body)
    db.add(user)
    await db.commit()
    return user
```

**After:**
```python
# Validation in the schema, business logic in the service, thin router
@router.post("/users", response_model=UserResponse, status_code=201)
async def create_user(body: UserCreate, deps: Annotated[CommonDeps, Depends()]):
    return await UserService(deps.db).create(body)
```

**Explanation:** the schema validates shape, the service owns the rule (unique email), the router only wires HTTP — each has one responsibility.

#### Open/Closed Principle (OCP)

Open for extension, closed for modification. Add behavior through new services/dependencies rather than editing existing handlers. New domains are added as new subpackages + routers, not by expanding a monolith.

#### Liskov Substitution Principle (LSP)

Subtypes must be substitutable for their base type. Favor composition over inheritance; when a repository or client has multiple implementations (e.g. a real vs. fake for tests), every implementation must honor the same contract so it can be swapped via `app.dependency_overrides` without breaking callers.

#### Interface Segregation Principle (ISP)

Prefer small, focused dependencies over one large one. Use narrow dependency-group classes (`CommonDeps`, `AdminDeps`) and specific `*Params` models so an endpoint depends only on what it needs, rather than a single god-dependency.

#### Dependency Inversion Principle (DIP)

Depend on abstractions. Services receive `AsyncSession` via injection rather than importing a global session; endpoints receive collaborators through `Depends(...)`. This keeps high-level logic decoupled from concrete infrastructure and makes everything overridable in tests.

```python
# Good: the session is injected, not constructed inside the service
class UserService:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db
```

### DRY (Don't Repeat Yourself)

Each piece of knowledge has a single authoritative representation.

**Before:**
```python
# Email normalization repeated in create and update paths
def create(data): email = data.email.strip().lower(); ...
def update(data): email = data.email.strip().lower(); ...
```

**After:**
```python
# Centralized once in the schema validator
class UserBase(BaseModel):
    email: EmailStr

    @field_validator("email", mode="before")
    @classmethod
    def normalize_email(cls, v: str) -> str:
        return v.strip().lower() if isinstance(v, str) else v
```

Extract shared CRUD into `BaseRepository`, shared validation into schema validators, and shared wiring into dependency-group classes.

## Coding Standards

### Language and Naming Conventions

- **English Only**: all identifiers, comments, docstrings, error/log messages, and commit messages in English.
- **Modules / functions / variables**: `snake_case` (e.g. `user_service.py`, `find_user_by_id`).
- **Classes**: `PascalCase` (e.g. `User`, `UserService`).
- **Constants**: `UPPER_SNAKE_CASE` (e.g. `MAX_USERS_PER_PAGE`).
- **Tables**: plural `snake_case` `__tablename__`; **schemas**: `XxxCreate/Update/Response/ListResponse/Params`; **services**: `XxxService`.

```python
# Good: English identifiers and messages
class UserService:
    async def find_by_id(self, user_id: int) -> User:
        user = await self.db.get(User, user_id)
        if user is None:
            raise NotFoundError("User not found with the provided ID")
        return user

# Avoid: non-English names/messages
class ServicioUsuario:
    async def buscar_por_id(self, id_usuario): ...  # ❌
```

### Python Typing

- **Type hints everywhere**: annotate all function parameters and return types.
- **Builtin generics**: `list[...]`, `dict[str, Any]`, `tuple[...]` — not `typing.List`/`Dict`.
- **Unions**: `X | None` — not `Optional[X]`.
- **Avoid `Any`**: use specific types or `object`; justify any use of `Any`.
- **mypy** should pass (recommended in CI).

```python
# Good
async def find_user_by_id(id_: int) -> User | None: ...

# Avoid
def process_data(data: Any) -> Any: ...
```

### Error Handling

Use a domain exception hierarchy carrying an HTTP status code, translated to responses by a single central handler. Never raise `HTTPException` deep inside business logic.

```python
# app/services/crud/shared/exceptions.py
class AppError(Exception):
    status_code: int = 500
    def __init__(self, message: str) -> None:
        self.message = message
        super().__init__(message)

class NotFoundError(AppError):       status_code = 404
class ConflictError(AppError):       status_code = 409
class ValidationError(AppError):     status_code = 400
class UnauthorizedError(AppError):   status_code = 401
class ForbiddenError(AppError):      status_code = 403
```

```python
# app/core/errors.py — central mapping to HTTP (see the real handlers there)
from fastapi import Request
from fastapi.responses import JSONResponse
from app.core.errors import AppError

@app.exception_handler(AppError)
async def app_error_handler(request: Request, exc: AppError) -> JSONResponse:
    body = {"error": {"code": exc.__class__.__name__, "message": exc.message}}
    return JSONResponse(status_code=exc.status_code, content=body)
```

### Validation Patterns

- **Validate at the edge**: request bodies and query params are validated by Pydantic schemas before the handler runs.
- **Business rules in services**: uniqueness, cross-entity consistency, and authorization checks belong in the service, raising `AppError` subclasses.
- FastAPI raises `RequestValidationError` (422) automatically for schema violations; customize it with an exception handler if a uniform envelope is required.

### Logging Standards

- Use the standard `logging` module (or the project's configured logger).
- Appropriate levels (`debug`/`info`/`warning`/`error`); include structured context.

```python
import logging
logger = logging.getLogger(__name__)

logger.info("User created", extra={"user_id": user.id})
logger.error("Failed to create user", extra={"error": str(error)})
```

## API Design Standards

### REST Endpoints

- Resource-based URLs, appropriate HTTP methods:

```
GET    /users          # List users
GET    /users/{id}     # Get user by ID
POST   /users          # Create new user
PUT    /users/{id}     # Update user
DELETE /users/{id}     # Delete user
```

### Request/Response Patterns

- JSON bodies; every route declares `response_model=`.
- Explicit status codes via `status.HTTP_*`.
- FastAPI auto-generates the OpenAPI schema from the Pydantic models and route signatures — it is not maintained by hand.

### Error Response Format

All errors follow one envelope, produced by the central handlers in `app/core/errors.py`
(the `AppError` handler, the validation handler, and the unhandled-exception handler). This is
the single source of truth for error shape — it must match `api-spec.yml`.

```jsonc
// 4xx / 5xx
{
  "error": {
    "code": "NotFoundError",     // machine-readable (usually the AppError subclass name)
    "message": "User not found", // human-readable
    "details": null,             // optional structured context (e.g. field errors); omitted when absent
    "request_id": "…"            // optional correlation id; present when available
  }
}
```

### CORS Configuration

Use Starlette's `CORSMiddleware`; restrict origins in production.

```python
from fastapi.middleware.cors import CORSMiddleware

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,   # explicit list, not "*", in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

## Dependency Injection

FastAPI's DI is the backbone of the architecture. Prefer the `Annotated[...]` style over the old default-value `= Depends()` style — it types correctly and is reusable.

**Session as a yield dependency** (one `AsyncSession` per request):

```python
# app/core/database.py
from sqlalchemy.ext.asyncio import AsyncSession
from typing import AsyncGenerator

async def get_db() -> AsyncGenerator[AsyncSession, None]:
    async with AsyncSessionLocal() as session:
        try:
            yield session
            await session.commit()
        except Exception:
            await session.rollback()
            raise            # re-raise so the error is not swallowed
```

**Dependency-group classes** bundle common dependencies so handlers stay clean:

```python
# app/services/shared/deps.py
from typing import Annotated
from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.database import get_db
from app.core.security import get_current_user, require_admin
from app.models.users import User

class CommonDeps:
    def __init__(
        self,
        db: Annotated[AsyncSession, Depends(get_db)],
        current_user: Annotated[User, Depends(get_current_user)],
    ) -> None:
        self.db = db
        self.current_user = current_user

class AdminDeps:
    def __init__(
        self,
        db: Annotated[AsyncSession, Depends(get_db)],
        current_user: Annotated[User, Depends(require_admin)],
    ) -> None:
        self.db = db
        self.current_user = current_user
```

**Standards:**
- Use `Annotated[T, Depends(...)]`; factor repeated deps into type aliases or dependency classes.
- Provide `db` through `get_db` (yield dependency) — never a module-global session.
- Group query params into a `*Params` model injected with `Annotated[FooParams, Depends()]`.
- In `yield` dependencies, use `try/finally` (or a context manager) and re-raise exceptions you don't convert.

## Database Patterns

### SQLAlchemy Models

- One async engine + one `async_sessionmaker(expire_on_commit=False)` for the whole app.
- Modern typed mapping (`Mapped` / `mapped_column`) on a shared `DeclarativeBase` with a deterministic naming convention for stable Alembic diffs.
- Eager-load relationships with `selectinload()` to avoid N+1; use `lazy="raise"` to catch accidental lazy I/O in async paths.

```python
# app/core/database.py
from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker
from sqlalchemy.orm import DeclarativeBase

engine = create_async_engine(settings.database_url, pool_pre_ping=True, pool_recycle=1800)
AsyncSessionLocal = async_sessionmaker(engine, expire_on_commit=False)

class Base(DeclarativeBase):
    pass
```

### Migrations (Alembic)

- All schema changes are version-controlled Alembic migrations — never `Base.metadata.create_all()` in production.
- `alembic/env.py` runs in **sync mode** using a sync DB URL (psycopg2) and imports `app.models` so autogenerate sees every table. Enable `compare_type=True` and `compare_server_default=True`.

```bash
# Create a migration (autogenerate)
alembic revision --autogenerate -m "descriptive_migration_name"

# Apply migrations
alembic upgrade head
```

> Review every autogenerated migration before committing — autogenerate misses some changes (enum edits, server defaults, data migrations).

### Repository Pattern

Use the generic `BaseRepository[T]` ([above](#repository-pattern)) for standard CRUD; put domain-specific queries in the service. The repository uses `flush()`; the request boundary commits.

## Testing Standards

The project targets strict quality. Use **pytest** + **pytest-asyncio** (`asyncio_mode = auto` in `pytest.ini`).

### Test File Structure
- `tests/` directory; files named `test_*.py`.
- Split unit tests (mocked `AsyncSession`) from endpoint/integration tests (live or in-process app).
- Target 90% coverage across branches, functions, lines, statements (requires `pytest-cov`).

### Test Case Naming & Structure (AAA)
Behavior-driven names, Arrange-Act-Assert:

```python
import pytest
from unittest.mock import AsyncMock
from sqlalchemy.ext.asyncio import AsyncSession

@pytest.mark.asyncio
async def test_should_return_user_when_found():
    # Arrange
    db = AsyncMock(spec=AsyncSession)
    db.get.return_value = User(id=1, first_name="John")
    service = UserService(db)

    # Act
    result = await service.get(1)

    # Assert
    assert result.id == 1
    db.get.assert_awaited_once()
```

### Endpoint Tests (in-process, async)
Use httpx `AsyncClient` + `ASGITransport`, and override infrastructure dependencies with `app.dependency_overrides` instead of patching:

```python
import pytest
from httpx import AsyncClient, ASGITransport
from app.main import app
from app.core.database import get_db

@pytest.mark.asyncio
async def test_should_create_user_when_valid():
    app.dependency_overrides[get_db] = override_get_db   # inject a test session
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        response = await client.post("/users", json={...})
    assert response.status_code == 201
    app.dependency_overrides.clear()
```

> `AsyncClient` does not trigger lifespan events — use `asgi-lifespan`'s `LifespanManager` if startup/shutdown must run.

### Coverage Categories
For each function cover: (1) happy path, (2) error handling (invalid input, missing data, DB errors), (3) edge cases (boundaries, `None`, empty), (4) validation / business rules, (5) integration points (external calls, DB).

### Mocking Standards
- Mock external dependencies (`AsyncMock(spec=AsyncSession)`, external clients).
- Mock the repository/session in service tests; override dependencies in endpoint tests.
- Keep tests isolated (fresh mocks per test) and fast (no real I/O in unit tests).

### Anti-Patterns to Avoid
- Testing implementation details instead of behavior.
- Real DB connections or external services in unit tests.
- Skipping error scenarios; overly coupled or overly complex setups.

## Performance Best Practices

### Async Correctness
- Use `async def` only when the whole path is async-capable (async driver + async session). If a library is blocking, use plain `def` and let FastAPI run it in a threadpool — **when in doubt, use `def`**.
- Never run blocking I/O (sync DB calls, `requests`, `time.sleep`) inside an `async def` handler — it blocks the event loop.
- Never share an `AsyncSession` across concurrent tasks; it is not concurrency-safe. One session per request.

### Query Optimization
- Select only needed columns; add indexes on frequently queried fields.
- Avoid N+1 with `selectinload()` / `joinedload()`:

```python
from sqlalchemy import select
from sqlalchemy.orm import selectinload

user = await db.scalar(
    select(User)
    .where(User.id == id_)
    .options(selectinload(User.addresses), selectinload(User.orders))
)
```

- Run independent awaitables concurrently with `asyncio.gather(...)` when safe (distinct sessions/resources).

### Error Handling Performance
- Return early; let domain errors propagate to the central handler rather than wrapping repeatedly.

## Security Best Practices

### Input Validation
- Validate all input via Pydantic schemas before it reaches business logic.
- Rely on SQLAlchemy parameterized queries (never string-format SQL) to prevent injection.

### Secrets & Configuration
- Never commit `.env` files or secrets.
- Load config via `pydantic-settings` and inject a cached settings instance:

```python
from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    database_url: str
    jwt_secret: str

@lru_cache
def get_settings() -> Settings:
    return Settings()
```

Validate required settings at import/startup (Pydantic does this automatically — a missing required field fails fast).

### Authentication & Hashing
- **JWT**: use **PyJWT** (`pyjwt`, `pyjwt[crypto]` for RSA/ECDSA). Do **not** use `python-jose` (known CVEs).
- **Password hashing**: use **pwdlib** with Argon2 (`pwdlib[argon2]`) — or bcrypt (~12 rounds) where already established. `passlib` only for legacy-hash compatibility.
- Auth is dependency-based: `OAuth2PasswordBearer` scheme + `get_current_user` dependency that verifies the token and raises 401 with `WWW-Authenticate: Bearer` on failure. Verify against a dummy hash even when the user is absent to avoid timing attacks.
- Role gates are separate dependencies (`require_admin`, etc.) layered on top of `get_current_user`.

### Cross-Cutting Concerns
If the project has cross-cutting concerns — multi-tenancy / row-level security, per-role authorization, a shared LLM/Anthropic client — these must be respected and never bypassed. For example, tenant-scoped tables must always filter by tenant; a service must never leak data across tenants. Document project-specific rules alongside this file.

## Development Workflow

### Git Workflow
- **Feature branches** with clear descriptive names.
- **Descriptive commits** in English; small, focused branches.
- **Code review** before merging.

### Development Commands

```bash
# This repo uses `uv` (no requirements.txt). Run everything through `uv run`.
uv sync                                    # install dependencies from uv.lock
uv run alembic upgrade head                # apply migrations
uv run uvicorn app.main:app --reload       # dev server with hot reload
uv run pytest                              # run tests
uv run python -m pytest -k "user"          # run a subset (use `python -m pytest` on Windows)
uv run pytest --cov=app --cov-report=term  # coverage (requires pytest-cov)
```

### Code Quality
- **ruff** (lint + import sort), **black** (format), **mypy** (types) — run before commit (recommended; add to `pyproject.toml` if absent).
- All tests passing before merge; TDD where appropriate.

```toml
# pyproject.toml (recommended tooling config)
[tool.ruff]
line-length = 100
target-version = "py311"

[tool.ruff.lint]
# B008: FastAPI's Depends()/Query()-in-default idiom is intentional, not a bug — ignore it.
ignore = ["B008"]

[tool.black]
line-length = 100

[tool.mypy]
python_version = "3.11"
disallow_untyped_defs = true
```

## Containerized Deployment

The service runs in containers (local via docker-compose, production via Docker/Kubernetes) — not as serverless functions.

- **Dockerfile**: base `python:3.11-slim`, install dependencies with **`uv`** (`uv sync` from `pyproject.toml` + `uv.lock`, no `requirements.txt`), run under `uvicorn`/`gunicorn` with uvicorn workers. See `backend/Dockerfile` for the real build (multi-stage, `dev` and `runner` targets).
- **Migrations**: run `alembic upgrade head` in the container entrypoint before starting the server.
- **Startup/shutdown**: use the modern `lifespan` context manager (not the deprecated `@app.on_event`).

```python
from contextlib import asynccontextmanager
from fastapi import FastAPI

@asynccontextmanager
async def lifespan(app: FastAPI):
    # startup: warm caches, verify connectivity, etc.
    yield
    # shutdown: dispose engine, flush clients, etc.
    await engine.dispose()

app = FastAPI(lifespan=lifespan)
```

```dockerfile
# Illustrative — the real backend/Dockerfile is multi-stage (dev / runner) and installs via uv.
FROM python:3.11-slim
WORKDIR /app
RUN pip install --no-cache-dir uv
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev
COPY . .
CMD ["uv", "run", "gunicorn", "app.main:app", "-k", "uvicorn.workers.UvicornWorker", \
     "--bind", "0.0.0.0:8000"]
```

This document is the foundation for maintaining code quality and consistency across the backend application. All team members should follow these practices to keep the codebase maintainable, scalable, and testable.
