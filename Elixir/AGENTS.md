# Agent instructions

## Performance

- Treat performance as a primary cross-cutting product requirement alongside
  correctness, security, and accessibility. A change is not complete when it
  makes representative workflows slower or more resource-intensive without a
  proportionate, documented user benefit.
- Prefer simple, dependency-light designs, bounded work, small payloads, and
  platform capabilities. Profile representative workloads before adding
  caching, memoization, concurrency, visual effects, or other complexity, then
  verify that the smallest targeted optimization improves the measured
  bottleneck.
- Verify performance in proportion to the change. Record relevant server query,
  payload, job, and memory evidence or frontend bundle, render, paint,
  interaction, and memory evidence when a change can materially affect them.
  Do not invent fixed performance promises without representative production
  evidence.

  ## Temporary processes

- Never leave task-started development servers, watchers, headless browsers, or
  other temporary background processes running after the task ends. Stop them
  when they are no longer needed, including when a task fails or is cancelled.
  Keep them running only when the user explicitly asks; leaving a preview link
  does not count as permission.
- Verify that each process and its child watchers have actually exited before
  reporting completion. Sending an interrupt is not sufficient if the process
  remains running or enters an interactive prompt.
- Track and clean up only processes started for the task. Do not stop
  pre-existing user processes.

## Function documentation

- Every public function must have a brief documentation comment describing what
  it does, which parameters it accepts, and which value or values it returns.
  Use `@doc` for Elixir functions and the appropriate documentation-comment
  format for other languages.

## Phoenix / Elixir

These rules apply to the Phoenix application.

### Project workflow

- Run Mix commands from root.
- Run `mix precommit` after completing changes and fix every failure.
- Use `Req` when an HTTP client is needed. Do not add `HTTPoison`, `Tesla`, or
  use Erlang's `:httpc`.

### Elixir

- Elixir lists do not support index-based access with access syntax.

  Do not write:

      items[index]

  Use pattern matching, `Enum.at/2`, or an appropriate `List` function.

- Variables are immutable and may be rebound only by assigning the result of an
  expression. Do not rebind inside `if`, `case`, or `cond` and expect the value
  to escape the block.

  Write:

      value =
        if condition do
          transform(value)
        else
          value
        end

- Do not nest multiple modules in one file.
- Do not use map access syntax on structs. Access ordinary struct fields
  directly and use the struct's public API when available. For changesets, use
  functions such as `Ecto.Changeset.get_field/2`.
- Prefer Elixir's `Time`, `Date`, `DateTime`, and `Calendar` modules before
  adding a date/time dependency.
- Never call `String.to_atom/1` with user-controlled input.
- Predicate function names should end in `?`. Reserve `is_*` names for guards.
- Give named OTP processes explicit names in their child specifications. For
  example:

      {DynamicSupervisor, name: Archipelago.DynamicSupervisor}

- Use `Task.async_stream/3` for bounded concurrent enumeration with
  back-pressure. Select an explicit timeout appropriate to the operation.

### Mix

- Read a task's documentation with `mix help TASK` before using an unfamiliar
  Mix task.
- Debug focused failures with a specific test file or `mix test --failed`.
- Avoid `mix deps.clean --all` unless dependency build artifacts are proven to
  be the cause.

### Tests

- Use `start_supervised!/1` for supervised processes in tests so they are
  cleaned up between cases.
- Do not use `Process.sleep/1` to synchronize tests.
- Monitor a process and assert its `:DOWN` message when testing termination:

      ref = Process.monitor(pid)
      assert_receive {:DOWN, ^ref, :process, ^pid, :normal}

- Use `_ = :sys.get_state(pid)` when a test needs to ensure a server has handled
  all earlier messages.

### Phoenix

- Group controllers and related JSON presentation modules by domain under
  `lib/<project_name>_web/controllers/<domain>/`. Module namespaces must mirror the
  directory, and controller tests must mirror both under
  `test/<project_name>_web/controllers/<domain>/`. Keep only genuinely shared web
  modules at a common parent level.

- Remember that the optional alias on a Phoenix router `scope` is automatically
  prefixed to route modules. Do not duplicate that prefix.

  For example:

      scope "/admin", ArchipelagoWeb.Admin do
        pipe_through :api

        get "/users", UserController, :index
      end

  This route resolves to `<ProjectName>Web.Admin.UserController`.

- Do not introduce `Phoenix.View`; it is not needed by modern Phoenix
  applications.

### Contexts and authorization

- Every context function that queries or acts on non-public data must accept
  the authorized user's `scope` as its final argument. Use that scope to
  constrain the query or authorize the action; never accept and ignore it.

  For example:

      Projects.get_project!(project_id, scope)
      Projects.update_project(project, attrs, scope)

- Context functions that operate exclusively on genuinely public data do not
  require a scope argument.

### Ecto

- Preload Ecto associations before response serialization or any other code
  that accesses them.
- Import `Ecto.Query` and other required modules explicitly in `seeds.exs`.
- Ecto schema fields use `:string` even when the database column type is
  `text`.
- `Ecto.Changeset.validate_number/3` does not support `allow_nil`. Validations
  run only when the field has a non-nil change unless explicitly designed
  otherwise.
- Use `Ecto.Changeset.get_field/2` to read changeset fields.
- Do not include programmatically assigned fields such as `user_id` in
  `cast/3`. Set them explicitly after authorization.
- Generate migrations with:

      mix ecto.gen.migration migration_name_using_underscores

## Task Completion

When everything is ready, ask yourself "Would senior software engineer approve this?" If not, iterate until the code meets that standard.
Before considering any coding task complete, verify results (invoke `psk-verify` skill).
After domain-related work, make sure every involved domain skill is up to date. If the implementation changed behavior described by a skill, update that skill before considering the work complete.
