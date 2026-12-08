import { expect, test } from "@playwright/test";

test("create an order in the admin and see it turn Synced", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", { name: "Commerce Events Admin" })).toBeVisible();
  await expect(page.getByTestId("sales").locator("tbody tr").first()).toBeVisible();

  await page.getByLabel("Channel").selectOption("bigcommerce");
  await page.getByLabel("Item").selectOption("TICKET-VIP");
  await page.getByLabel("Qty").fill("3");
  await page.getByRole("button", { name: "Create order" }).click();

  const message = page.getByTestId("message");
  await expect(message).toContainText("created, correlation");
  const correlation = (await message.innerText()).split("correlation ")[1].trim();

  const row = page.getByTestId("orders").locator("tbody tr", { hasText: correlation });
  await expect(row.locator(".badge")).toHaveText("Synced", { timeout: 45_000 });
  if (process.env.SHOT) await page.screenshot({ path: process.env.SHOT, fullPage: true });
});
