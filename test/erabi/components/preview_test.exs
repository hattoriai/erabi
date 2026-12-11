defmodule Erabi.Components.PreviewTest do
  # The server's preview of the closed field: the elements and classes that
  # the hook's build() and render() make, so that the page has its look
  # before the hook mounts.
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import Erabi.Components

  alias Erabi.Components.Preview

  defp preview(html),
    do: html |> LazyHTML.from_fragment() |> LazyHTML.query("[data-part=preview]")

  defp texts(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.map(&LazyHTML.text/1)

  defp count(doc, selector), do: doc |> LazyHTML.query(selector) |> Enum.count()

  defp attribute(doc, selector, name),
    do: doc |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

  test "the preview is inert, hidden from screen readers, and after the select" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.select name="status" options={["todo", "done"]} />
      """)

    doc = LazyHTML.from_fragment(html)

    assert 1 ==
             count(
               doc,
               "select.erabi-native + .erabi-field.erabi-field-preview[data-part=preview]"
             )

    assert ["true"] == attribute(doc, "[data-part=preview]", "aria-hidden")
    assert [""] == attribute(doc, "[data-part=preview]", "inert")
    assert ["select"] == attribute(doc, "[data-part=preview]", "data-kind")
    # The select stays the control: the preview has nothing to focus.
    assert 0 == count(doc, "[data-part=preview] [role], [data-part=preview] [tabindex='0']")
  end

  test "an empty select shows its placeholder, or the word to choose" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.select name="a" options={["x"]} placeholder="Any status" />
      <.select name="b" options={["x"]} />
      """)

    assert ["Any status", "Choose…"] == html |> preview() |> texts(".erabi-placeholder")
  end

  test "a select shows the label of its value, a color as its chip" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.select name="a" value="doing" options={[%{value: "doing", label: "In progress"}]} />
      <.select name="b" value="red" options={[%{value: "red", label: "Urgent", color: :red}]} />
      """)

    doc = preview(html)
    assert ["In progress", "Urgent"] == texts(doc, ".erabi-values .erabi-label")
    assert ["red"] == attribute(doc, ".erabi-chip", "data-color")
    assert 0 == count(doc, ".erabi-placeholder")
  end

  test "a multi-select shows a chip for each value, with its color and its remove mark" do
    options = [
      %{value: "bug", label: "Bug", color: :red},
      %{value: "ui", label: "UI", color: "#3f6f8f"},
      %{value: "docs", label: "Docs"}
    ]

    assigns = %{options: options}

    html =
      rendered_to_string(~H"""
      <.multi_select name="labels" value={["bug", "ui", "gone"]} options={@options} />
      """)

    doc = preview(html)
    assert ["Bug", "UI", "gone"] == texts(doc, ".erabi-chip .erabi-chip-label")
    assert ["bug", "ui", "gone"] == attribute(doc, ".erabi-chip", "data-value")
    assert ["red"] == attribute(doc, ".erabi-chip[data-color]", "data-color")
    assert ["--erabi-chip-color: #3f6f8f"] == attribute(doc, ".erabi-chip[style]", "style")
    assert 3 == count(doc, ".erabi-chip .erabi-remove .erabi-icon-close")
    assert 0 == count(doc, ".erabi-placeholder")
    # A picker of several values has no button to clear them.
    assert 0 == count(doc, ".erabi-clear")
  end

  test "an empty multi-select shows its placeholder; a disabled one has no remove marks" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.multi_select name="a" options={["x"]} placeholder="All organizations" />
      <.multi_select name="b" value={["x"]} options={["x"]} disabled />
      """)

    doc = preview(html)
    assert ["All organizations"] == texts(doc, ".erabi-placeholder")
    assert 0 == count(doc, ".erabi-remove")
    assert ["true"] == attribute(doc, "[data-kind=multi_select][aria-disabled]", "aria-disabled")
  end

  test "a clear button shows only with a value" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.select name="a" value="x" options={["x"]} />
      <.select name="b" options={["x"]} />
      """)

    doc = preview(html)

    assert 1 ==
             count(
               doc,
               "[data-part=preview]:has(.erabi-chip, .erabi-label) .erabi-clear:not([hidden])"
             )

    assert 1 == count(doc, "[data-part=preview]:has(.erabi-placeholder) .erabi-clear[hidden]")
  end

  test "a combobox and tags have their box, with the value of a combobox" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.combobox name="city" value="lis" options={[%{value: "lis", label: "Lisbon"}]} />
      <.tags name="tags" value={["a"]} options={["a"]} />
      """)

    doc = preview(html)
    assert ["Lisbon"] == attribute(doc, "[data-kind=combobox] .erabi-input", "value")
    assert [] == attribute(doc, "[data-kind=tags] .erabi-input", "value")
    assert ["Choose…", "Search…"] == attribute(doc, ".erabi-input", "placeholder")
    assert ["-1", "-1"] == attribute(doc, ".erabi-input", "tabindex")
    assert ["a"] == texts(doc, ".erabi-chip-label")
    # A box to type in has no placeholder beside it.
    assert 0 == count(doc, ".erabi-placeholder")
  end

  test "a person shows their avatar, or their initials on their color, and an agent its badge" do
    assigns = %{
      people: [
        %{id: 1, name: "Ada Lovelace", avatar: "/ada.png"},
        %{id: 2, name: "grace", color: :blue},
        %{id: 3, name: "Reviewer", kind: :agent}
      ]
    }

    html =
      rendered_to_string(~H"""
      <.person_picker name="a" value={1} people={@people} />
      <.person_picker name="b" value={[2, 3]} people={@people} multiple />
      <.person_picker name="c" value={3} people={@people} />
      """)

    doc = preview(html)
    assert ["/ada.png"] == attribute(doc, ".erabi-avatar img", "src")
    assert ["G", "R", "R"] == texts(doc, ".erabi-initials")

    assert ["--erabi-avatar-color: var(--erabi-blue-text)"] ==
             attribute(doc, ".erabi-avatar[style]", "style")

    assert ["human", "human", "agent", "agent"] == attribute(doc, ".erabi-avatar", "data-kind")
    assert ["Agent"] == texts(doc, ".erabi-badge")
    # A person's chip stays neutral.
    assert 0 == count(doc, ".erabi-chip[data-color]")
  end

  test "a color shows its sample and its name" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.color_picker name="a" value="blue" />
      <.color_picker name="b" value="#ABC" custom />
      """)

    doc = preview(html)
    assert ["Blue", "#ABC"] == texts(doc, ".erabi-label")
    assert ["blue"] == attribute(doc, ".erabi-sample[data-color]", "data-color")
    assert ["--erabi-sample: #aabbcc"] == attribute(doc, ".erabi-sample-solid", "style")
  end

  test "an emoji shows itself and its name" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.emoji_picker name="icon" value="🎉" />
      """)

    doc = preview(html)
    assert ["🎉"] == texts(doc, ".erabi-emoji-glyph")
    assert ["Party popper"] == texts(doc, ".erabi-label")
  end

  test "an option's icon is drawn by the icon slot" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.select name="a" value="r" options={[%{value: "r", label: "Rocket", icon: "rocket"}]}>
        <:icon :let={name}><i class={"i-#{name}"}></i></:icon>
      </.select>
      """)

    assert 1 == html |> preview() |> count(".erabi-option-icon i.i-rocket")
  end

  test "an invalid field is marked, on the box to type in for a combobox" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.select name="a" options={["x"]} aria-invalid="true" />
      <.combobox name="b" options={["x"]} aria-invalid="true" />
      """)

    doc = preview(html)
    assert ["select"] == attribute(doc, "[data-part=preview][aria-invalid]", "data-kind")
    assert ["true"] == attribute(doc, ".erabi-input", "aria-invalid")
  end

  test "the icons are the hook's" do
    source = File.read!(Path.expand("../../../assets/src/dom.ts", __DIR__))

    for {name, paths} <- Preview.icons() do
      [_, body] = Regex.run(~r/\n  #{name}: \[([^\]]*)\]/, source)
      assert paths == Regex.scan(~r/"([^"]*)"/, body, capture: :all_but_first) |> List.flatten()
    end
  end

  test "the initials are the hook's" do
    assert "AL" == Preview.initials("Ada Lovelace")
    assert "AB" == Preview.initials("  ada   middle  bea ")
    assert "É" == Preview.initials("élodie")
  end
end
