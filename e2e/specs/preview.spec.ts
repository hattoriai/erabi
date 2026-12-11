import { expect, test, type Browser, type Page } from "@playwright/test";
import { openPage } from "./support";

// Before its hook mounts, a picker shows the server's preview of its closed
// field (Erabi.Components.Preview): the same box, at the same place, with
// the same pixels, so that nothing changes on the page as the hook mounts.

/** The page with the bundle refused: the browser runs scripts, but no hook mounts. */
async function openUnmounted(page: Page, path = "/"): Promise<void> {
  await page.route("**/assets/erabi*.js", (route) => route.abort());
  await page.goto(path);
  await page.evaluate(() => document.fonts.ready);
}

/** Each picker of the task form, by its id: its box, and a screenshot of its field. */
async function fields(page: Page): Promise<Map<string, { box: DOMRect; png: Buffer }>> {
  const pickers = page.locator("main form [phx-hook=Erabi]");
  const ids = await pickers.evaluateAll((els) => els.map((el) => el.id));
  const result = new Map<string, { box: DOMRect; png: Buffer }>();
  for (const id of ids) {
    const picker = page.locator(`#${id}`);
    const box = await picker.evaluate((el) => el.getBoundingClientRect().toJSON() as DOMRect);
    const png = await picker.locator(":scope > .erabi-field").screenshot({ animations: "disabled", caret: "hide" });
    result.set(id, { box, png });
  }
  return result;
}

/** How many pixels of two PNGs differ, by the canvas of a page. */
async function differentPixels(page: Page, a: Buffer, b: Buffer): Promise<number> {
  return page.evaluate(
    async ([one, two]) => {
      const load = async (base64: string) => {
        const image = new Image();
        image.src = `data:image/png;base64,${base64}`;
        await image.decode();
        const canvas = document.createElement("canvas");
        canvas.width = image.width;
        canvas.height = image.height;
        const context = canvas.getContext("2d")!;
        context.drawImage(image, 0, 0);
        return context.getImageData(0, 0, image.width, image.height);
      };
      const [x, y] = await Promise.all([load(one), load(two)]);
      if (x.width !== y.width || x.height !== y.height) return Number.POSITIVE_INFINITY;
      let different = 0;
      for (let i = 0; i < x.data.length; i += 4) {
        const delta = Math.max(...[0, 1, 2, 3].map((k) => Math.abs(x.data[i + k]! - y.data[i + k]!)));
        if (delta > 16) different++;
      }
      return different;
    },
    [a.toString("base64"), b.toString("base64")] as const,
  );
}

async function compare(browser: Browser, page: Page, path: string): Promise<void> {
  const before = await browser.newPage();
  await openUnmounted(before, path);
  await expect(before.locator(".erabi-field-preview").first()).toBeVisible();
  await expect(before.locator(".erabi.erabi-ready")).toHaveCount(0);
  const unmounted = await fields(before);

  await openPage(page, path);
  await page.mouse.move(0, 0);
  await page.evaluate(() => document.fonts.ready);
  // The pictures of people load as they come into view: wait for them.
  await page.evaluate(() => Promise.all(Array.from(document.images, (image) => image.decode().catch(() => {}))));
  await before.evaluate(() => Promise.all(Array.from(document.images, (image) => image.decode().catch(() => {}))));
  const mounted = await fields(page);

  expect([...mounted.keys()]).toEqual([...unmounted.keys()]);
  for (const [id, after] of mounted) {
    const first = unmounted.get(id)!;
    expect.soft(first.box, `the box of ${id}`).toEqual(after.box);
    const different = await differentPixels(page, first.png, after.png);
    if (different > 0) {
      await test.info().attach(`${id} before`, { body: first.png, contentType: "image/png" });
      await test.info().attach(`${id} after`, { body: after.png, contentType: "image/png" });
    }
    expect.soft(different, `the pixels of ${id}`).toBe(0);
  }
  await before.close();
}

test.describe("the preview before the hook mounts", () => {
  test("each picker has the box and the pixels that it has after the hook mounts", async ({ browser, page }) => {
    await compare(browser, page, "/");
  });

  test("so in the Sumi theme, dark", async ({ browser, page }) => {
    await compare(browser, page, "/?theme=sumi&dark=1");
  });

  test("the hook takes the preview away, and the select stays the form's", async ({ page }) => {
    await openPage(page);
    await expect(page.locator("[data-part=preview]")).toHaveCount(0);
    await expect(page.locator("#task_status_picker > .erabi-field")).toHaveCount(1);
  });

  test("a picker of an entry the app did not import is its select again", async ({ page }) => {
    await openPage(page, "/?nocolor");
    const color = page.locator("#task_color_picker");
    await expect(color.locator("[data-part=preview]")).toHaveCount(0);
    await expect(color.locator("select.erabi-native")).toBeVisible();
  });
});

test.describe("without JavaScript", () => {
  test.use({ javaScriptEnabled: false });

  test("the select is the field, and the preview is hidden", async ({ page }) => {
    await page.goto("/");
    const status = page.locator("#task_status_picker");
    await expect(status.locator("select.erabi-native")).toBeVisible();
    await expect(status.locator("[data-part=preview]")).toBeHidden();
  });
});
