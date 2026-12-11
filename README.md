# Erabi

![Erabi — Pickers for Phoenix](https://raw.githubusercontent.com/hattoriai/erabi/main/media/banner.png)

<p>
  <a href="https://hex.pm/packages/erabi">
    <img alt="Hex Version" src="https://img.shields.io/hexpm/v/erabi.svg">
  </a>
  <a href="https://hexdocs.pm/erabi">
    <img src="https://img.shields.io/badge/docs-hexdocs-blue" alt="HexDocs">
  </a>
  <a href="https://github.com/hattoriai/erabi/actions">
    <img alt="CI Status" src="https://github.com/hattoriai/erabi/actions/workflows/ci.yml/badge.svg">
  </a>
</p>

**Selects, multi-selects, comboboxes, tags, and people, color and emoji
pickers for Phoenix LiveView.**

Erabi (選び, "choosing") gives your forms the pickers of a modern app, as
function components. Each one is a real form field: it posts what a
`<select>` would, so `phx-change`, `phx-submit` and your changesets work
as they are. For dates, see its sibling [Koyomi](https://hex.pm/packages/koyomi).

![Erabi's pickers in a task form: a status, a priority, labels as colored chips with their list open, tags, reviewers with avatars, and an emoji](https://raw.githubusercontent.com/hattoriai/erabi/main/media/pickers.png)

## Features

- **Eight pickers**: `select`, `multi_select`, `combobox`, `tags`,
  `person_picker`, `color_picker`, `emoji_picker` and `icon_picker`.
- **Your options as they are**: lists, tuples, keyword lists, maps with
  colors, icons, hints and groups, or your own structs.
- **The same rules on both sides**: `required`, `min`, `max`, `create`,
  lengths and patterns, checked in the browser and again in your
  changeset with `Erabi.Changeset`.
- **Search as you type**, in the browser or on the server with one
  function, and lists of thousands of options drawn a screen at a time.
- **Accessible**: the WAI-ARIA combobox and listbox patterns, full
  keyboard support and screen reader announcements.
- **Made for phones**: each popup opens as a sheet above the keyboard.
- **In eight languages**, and in yours with `messages` or Gettext.
- **No Node.js in your app**: a prebuilt bundle of 14 KB gzipped, with
  the color (6 KB) and emoji (7 KB) pickers in entries of their own.
- **Tested without a browser**: `Erabi.Test` chooses and searches in
  `Phoenix.LiveViewTest`.

## Installation

Erabi needs Elixir 1.18, Phoenix 1.7.14, Phoenix LiveView 1.1 and Ecto
3.13, or later. Add it to your deps in `mix.exs`:

```elixir
def deps do
  [
    {:erabi, "~> 0.3"}
  ]
end
```

Then run the installer. It adds the hook to `assets/js/app.js` and the
style sheet to `assets/css/app.css`:

```sh
mix deps.get
mix erabi.install
```

To make these changes by hand, see the [Quickstart](guides/quickstart.md).

## Usage

Import the components in the `html_helpers` of your web module:

```elixir
import Erabi.Components
```

Give each picker a form field and its options:

```heex
<.form for={@form} phx-change="validate" phx-submit="save">
  <.select field={@form[:status]} options={@statuses} />
  <.multi_select field={@form[:labels]} options={@labels} max={3} />
  <.person_picker field={@form[:owner_id]} people={@members} me={@current_user} />
</.form>
```

An option can have a color, an icon, a hint or a group:

```elixir
@statuses [
  %{value: :todo, label: "To do", color: :gray},
  %{value: :doing, label: "In progress", color: :yellow},
  %{value: :done, label: "Done", color: :green}
]
```

Check the same rules on the server:

```elixir
def changeset(task, params) do
  task
  |> cast(params, [:status, :labels])
  |> Erabi.Changeset.validate_choice(:status, [required: true], options: @statuses)
  |> Erabi.Changeset.validate_choice(:labels, [max: 3], options: Labels.all())
end
```

To search on the server as people type, add `on_mount Erabi.Live` to the
LiveView and give the picker a function:

```heex
<.combobox field={@form[:city_id]} search={&Places.cities/1} selected={@city} />
```

## Guides

| Guide | |
| --- | --- |
| [Quickstart](guides/quickstart.md) | Your first picker, step by step |
| [Pickers](guides/pickers.md) | The eight pickers and their attributes |
| [Options](guides/options.md) | Labels, colors, icons, groups, people, and how options match |
| [Forms](guides/forms.md) | What a picker posts, errors, labels, and the page before the hook mounts |
| [Rules](guides/rules.md) | The same rules in the browser and in the changeset |
| [Search](guides/server-search.md) | Options from the server as people type |
| [Testing](guides/testing.md) | `Erabi.Test` in `Phoenix.LiveViewTest` |
| [Theming](guides/theming.md) | CSS custom properties, dark mode, the palette and the Sumi theme |
| [Accessibility](guides/accessibility.md) | The keyboard and screen readers |
| [Grids](guides/grids.md) | Pickers as cell editors in [Masu](https://hex.pm/packages/masu) tables |
| [Choosing together](guides/choosing.md) | Who else is choosing, with [Issho](https://hex.pm/packages/issho) |
| [Known limits](guides/limits.md) | What Erabi does not do yet |

## Contributing

Bug reports and pull requests are welcome. See
[CONTRIBUTING.md](https://github.com/hattoriai/erabi/blob/main/CONTRIBUTING.md)
for how to run the development server and the tests, and for what a pull
request needs.

## License

Erabi is released under the MIT License: see `LICENSE`. Its icons come
from Lucide (ISC License): see `NOTICE`.

Erabi is made by [Hattori AI](https://github.com/hattoriai), together
with [Koyomi](https://hex.pm/packages/koyomi) (dates),
[Masu](https://hex.pm/packages/masu) (tables) and
[Issho](https://hex.pm/packages/issho) (collaboration).
