defmodule Erabi.Components.Preview do
  @moduledoc false

  # The closed field of a picker, drawn on the server: the same elements and
  # classes as the field that the hook builds (assets/src/picker.ts,
  # colorpicker.ts and emojipicker.ts), so that the page has its look
  # before the hook mounts. It is inert and hidden from screen readers:
  # the native <select> stays the control until the hook mounts, and the
  # hook removes the preview. The CSS shows it only when the browser runs
  # scripts; without them, the native <select> is the field.

  use Phoenix.Component

  alias Erabi.Option

  # The palette of option colors, as the hook has it.
  @palette ~w(gray brown orange yellow green blue purple pink red)

  # Lucide's shapes (https://lucide.dev, ISC licence, see NOTICE), as in
  # assets/src/dom.ts.
  @icons %{
    chevron: ["m6 9 6 6 6-6"],
    close: ["M18 6 6 18", "m6 6 12 12"]
  }

  @doc false
  def icons, do: @icons

  attr :kind, :atom, required: true
  attr :multiple, :boolean, required: true
  attr :values, :list, required: true, doc: "the chosen values, as texts"
  attr :options, :list, required: true, doc: "the options and the chosen ones, as `Erabi.Option`s"
  attr :placeholder, :string, default: nil
  attr :words, :map, required: true
  attr :locale, :string, required: true
  attr :clearable, :boolean, default: false
  attr :disabled, :boolean, default: false
  attr :readonly, :boolean, default: false
  attr :invalid, :boolean, default: false
  attr :icon, :list, default: []

  def preview(assigns) do
    chosen = Enum.map(assigns.values, &option_of(assigns.options, &1, assigns.kind))
    typing = assigns.kind in [:combobox, :tags]

    assigns =
      assign(assigns,
        chosen: chosen,
        typing: typing,
        inactive: assigns.disabled or assigns.readonly,
        data_kind: data_kind(assigns.kind),
        clear: clear?(assigns),
        icons: assigns.icon != []
      )

    ~H"""
    <div
      class="erabi-field erabi-field-preview"
      data-part="preview"
      data-kind={@data_kind}
      aria-hidden="true"
      inert
      aria-invalid={!@typing && @invalid && "true"}
      aria-disabled={!@typing && @disabled && "true"}
      aria-readonly={!@typing && @readonly && "true"}
    >
      <span class="erabi-values"><.values {assigns} /></span>
      <input
        :if={@typing}
        type="text"
        class="erabi-input"
        tabindex="-1"
        placeholder={@placeholder || typing_placeholder(@kind, @words)}
        value={@kind == :combobox && List.first(@chosen) && List.first(@chosen).label}
        aria-invalid={@invalid && "true"}
        disabled={@disabled}
        readonly={@readonly}
      />
      <button
        :if={@clear}
        type="button"
        class="erabi-clear"
        tabindex="-1"
        hidden={@chosen == [] or @inactive}
      >
        <.icon name={:close} />
      </button>
      <span class="erabi-chevron" aria-hidden="true"><.icon name={:chevron} /></span>
    </div>
    """
  end

  # What the values show, as the hooks' render() draws it.
  defp values(%{kind: :color, chosen: [o | _]} = assigns) do
    assigns = assign(assigns, :o, o)

    ~H"""
    <.sample color={(@o.color && to_string(@o.color)) || @o.label} /><span class="erabi-label">{@o.label}</span>
    """
  end

  defp values(%{kind: kind, chosen: [o | _]} = assigns) when kind in [:emoji, :icon] do
    assigns = assign(assigns, :o, o)

    ~H"""
    <%= if @o.icon do %>
      <span class="erabi-option-icon" aria-hidden="true">{render_slot(@icon, @o.icon)}</span><span class="erabi-label">{@o.label}</span>
    <% else %>
      <span class="erabi-emoji-glyph" aria-hidden="true">{Option.param(@o.value)}</span><span class="erabi-label">{heading(@o.label)}</span>
    <% end %>
    """
  end

  defp values(%{multiple: true} = assigns) do
    ~H"""
    <.chip :for={o <- @chosen} o={o} inactive={@inactive} icon={@icon} icons={@icons} /><.placeholder
      :if={@chosen == [] and not @typing}
      placeholder={@placeholder}
      words={@words}
    />
    """
  end

  defp values(%{kind: :combobox, chosen: [o | _]} = assigns) do
    assigns = assign(assigns, :o, o)

    ~H"""
    <.visual :if={@o.avatar || @o.kind || @o.color || @o.icon} o={@o} icon={@icon} icons={@icons} />
    """
  end

  defp values(%{kind: :combobox} = assigns), do: ~H""

  defp values(%{chosen: [o | _]} = assigns) do
    assigns = assign(assigns, :o, o)

    ~H"""
    <%= if painted?(@o) do %>
      <span class="erabi-chip" {paint(@o.color)}><span class="erabi-label">{@o.label}</span></span>
    <% else %>
      <.visual o={@o} icon={@icon} icons={@icons} /><span class="erabi-label">{@o.label}</span>
    <% end %>
    <span :if={@o.kind == :agent} class="erabi-badge">{@words["agent"]}</span>
    """
  end

  defp values(assigns) do
    ~H"""
    <.placeholder placeholder={@placeholder} words={@words} />
    """
  end

  attr :placeholder, :string, default: nil
  attr :words, :map, required: true

  defp placeholder(assigns) do
    ~H"""
    <span class="erabi-placeholder">{@placeholder || @words["choose"]}</span>
    """
  end

  attr :o, Option, required: true
  attr :inactive, :boolean, required: true
  attr :icon, :list, required: true
  attr :icons, :boolean, required: true

  defp chip(assigns) do
    ~H"""
    <span
      class="erabi-chip"
      data-value={Option.param(@o.value)}
      {if(@o.kind || @o.avatar, do: %{}, else: paint(@o.color))}
    >
      <.visual o={@o} icon={@icon} icons={@icons} /><span class="erabi-chip-label">{@o.label}</span><span
        :if={!@inactive}
        class="erabi-remove"
        aria-hidden="true"
      ><.icon name={:close} /></span>
    </span>
    """
  end

  attr :o, Option, required: true
  attr :icon, :list, required: true
  attr :icons, :boolean, required: true

  # An option's avatar or icon, as the hook's visual().
  defp visual(%{o: o} = assigns) when not is_nil(o.avatar) or not is_nil(o.kind) do
    ~H"""
    <span
      class="erabi-avatar"
      data-kind={Atom.to_string(@o.kind || :human)}
      aria-hidden="true"
      {avatar_color(@o.color)}
    >
      <img :if={@o.avatar} src={@o.avatar} alt="" loading="lazy" /><span
        :if={!@o.avatar}
        class="erabi-initials"
      >{initials(@o.label)}</span>
    </span>
    """
  end

  defp visual(%{o: %{icon: icon}, icons: true} = assigns) when not is_nil(icon) do
    ~H"""
    <span class="erabi-option-icon" aria-hidden="true">{render_slot(@icon, @o.icon)}</span>
    """
  end

  defp visual(assigns), do: ~H""

  attr :color, :string, required: true

  # A color's sample, as the color picker's sample(color, true).
  defp sample(%{color: color} = assigns) when color in @palette do
    ~H"""
    <span class="erabi-sample erabi-chip erabi-sample-small" data-color={@color} aria-hidden="true">A</span>
    """
  end

  defp sample(assigns) do
    ~H"""
    <span
      class="erabi-sample erabi-sample-solid erabi-sample-small"
      aria-hidden="true"
      style={"--erabi-sample: #{normalize_hex(@color)}"}
    >
    </span>
    """
  end

  attr :name, :atom, required: true

  @doc false
  def icon(assigns) do
    assigns = assign(assigns, :paths, Map.fetch!(@icons, assigns.name))

    ~H"""
    <svg viewBox="0 0 24 24" aria-hidden="true" class={"erabi-icon erabi-icon-#{@name}"}><path
        :for={d <- @paths}
        d={d}
      /></svg>
    """
  end

  # The option of a value, as the hook's optionOf(): a value that is no
  # option is its own label. In a picker of people, each option is a
  # person, a human unless it says so (the hook's personal()).
  defp option_of(options, value, kind) do
    case Enum.find(options, &(Option.param(&1.value) == value)) do
      nil -> Option.new(value: value)
      %Option{kind: nil} = option when kind == :person -> %{option | kind: :human}
      option -> option
    end
  end

  # The kind of the field, as the hook names it in data-kind.
  defp data_kind(:multi_select), do: "multi_select"
  defp data_kind(kind), do: Atom.to_string(kind)

  # Only a picker of one value has a button to clear it (the color, emoji
  # and icon pickers are of one value).
  defp clear?(%{clearable: true, multiple: false}), do: true
  defp clear?(_assigns), do: false

  defp typing_placeholder(:tags, words), do: words["search"]
  defp typing_placeholder(_kind, words), do: words["choose"]

  # A single value of a color (and no avatar) is drawn as its chip.
  defp painted?(o), do: o.color != nil and o.avatar == nil and o.kind == nil

  defp paint(nil), do: %{}

  defp paint(color) do
    color = to_string(color)

    if color in @palette,
      do: %{"data-color" => color},
      else: %{"style" => "--erabi-chip-color: #{color}"}
  end

  defp avatar_color(nil), do: %{}
  defp avatar_color(color), do: %{"style" => "--erabi-avatar-color: #{palette_color(color)}"}

  defp palette_color(color) do
    color = to_string(color)
    if color in @palette, do: "var(--erabi-#{color}-text)", else: color
  end

  @doc false
  # A person's initials, as the hook's initials(): "Ada Lovelace" is "AL".
  def initials(name) do
    words = name |> to_string() |> String.split(~r/\s+/u, trim: true)
    words = if length(words) > 1, do: [hd(words), List.last(words)], else: words
    Enum.map_join(words, &(&1 |> String.first() |> String.upcase()))
  end

  # The first letter in upper case, as the emoji picker's heading().
  defp heading(nil), do: ""

  defp heading(text) do
    {first, rest} = String.split_at(text, 1)
    String.upcase(first) <> rest
  end

  defp normalize_hex("#" <> hex = color) do
    case String.downcase(hex) do
      <<a, b, c>> -> <<?#, a, a, b, b, c, c>>
      <<_::binary-size(6)>> = six -> "#" <> six
      _ -> color
    end
  end

  defp normalize_hex(color), do: color
end
