# Quickstart

A status for tasks, from a list of colored options, checked on the
server as in the browser.

## 1. Install

Add `{:erabi, "~> 0.3"}` to your deps, then:

```sh
mix deps.get
mix erabi.install
```

The installer adds the `Erabi` hook to `assets/js/app.js` and the style
sheet to `assets/css/app.css`, and prints what it changed. Give
`--dry-run` to see the changes first. It does not add what a file already
has, so you can run it again.

### Or make the changes by hand

Import the hook in `assets/js/app.js` and add it to the hooks of the
`LiveSocket`:

```js
import { Erabi } from "erabi"

const liveSocket = new LiveSocket("/live", Socket, {
  params: {_csrf_token: csrfToken},
  hooks: {...colocatedHooks, Erabi},
})
```

If you use `color_picker`, `emoji_picker` or `icon_picker` (or such a
column in Masu), import their entries too. They are bundles of their own
(6 and 7 KB gzipped), so that apps without them do not load them. Without
the import, such a picker stays the browser's `<select>`, and the console
says what is missing:

```js
import "erabi/color"
import "erabi/emoji"
```

The emoji picker fetches its emoji (a file for the page's language) from
your endpoint. Serve them with this line, above the endpoint's own
`Plug.Static`:

```elixir
plug Plug.Static, at: "/erabi/emoji", from: {:erabi, "priv/emoji"}, gzip: true
```

Import the style sheet below the other `@import` lines of
`assets/css/app.css`. The second line is the Sumi theme, the design
system of Hattori AI, which follows Sumi's seven themes and their
accents:

```css
@import "../../deps/erabi/priv/static/erabi.css";
/* @import "../../deps/erabi/priv/static/erabi-sumi.css"; */
```

`import { Erabi } from "erabi"` resolves through the `NODE_PATH` of your
esbuild profile, which must have `deps/`. The Phoenix generators already
set it. If your profile has no `NODE_PATH`, add it in `config/config.exs`:

```elixir
env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
```

## 2. The options

```elixir
defmodule MyApp.Tasks do
  def statuses do
    [
      %{value: :todo, label: "To do", color: :gray},
      %{value: :doing, label: "In progress", color: :yellow},
      %{value: :done, label: "Done", color: :green}
    ]
  end
end
```

## 3. The changeset

The schema's field is an `Ecto.Enum`, as it would be for a `<select>`;
`Erabi.Changeset.validate_choice/4` checks the picker's rules on the
server:

```elixir
schema "tasks" do
  field :status, Ecto.Enum, values: [:todo, :doing, :done]
end

def changeset(task, params) do
  task
  |> cast(params, [:status])
  |> Erabi.Changeset.validate_choice(:status, [required: true], options: MyApp.Tasks.statuses())
end
```

## 4. The picker

Import the components in the `html_helpers` of your web module:

```elixir
import Erabi.Components
```

and put the picker in the form:

```heex
<.form for={@form} id="task-form" phx-change="validate" phx-submit="save">
  <label for={@form[:status].id}>Status</label>
  <.select field={@form[:status]} options={MyApp.Tasks.statuses()} required />
  <button>Save</button>
</.form>
```

The picker posts `task[status]` as a `<select>` would: `phx-change` and
`phx-submit` get it as they are. Before the hook mounts, the page shows
the closed field as the hook will draw it; with JavaScript off, the
picker *is* that `<select>`.

## 5. A test

```elixir
import Erabi.Test

test "a task is done", %{conn: conn} do
  {:ok, view, _html} = live(conn, ~p"/tasks/1")
  assert choices(view, "task_status_picker") == ["To do", "In progress", "Done"]
  html = choose(view, "task_status_picker", :done)
  assert html =~ "Done"
end
```

Next: the [Pickers](pickers.md) and [Options](options.md) guides.
