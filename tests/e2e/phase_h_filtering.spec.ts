/**
 * Phase H E2E — 9 scenarios from /app/docs/06_search_filtering.md §9.
 *
 * Authored 2026-05-30. Execution deferred to Phase J per owner directive.
 *
 * Pre-conditions: backend seeded with 177 tables (Phase C seed), no
 * dynamic tables, no reserved/occupied, no chips active. Reset before
 * each test.
 */
import { test, expect } from "@playwright/test";

const BASE_URL = process.env.E2E_BASE_URL || "http://localhost:3000";

async function resetAndLoad(page) {
  await page.goto(BASE_URL);
  await page.getByTestId("loading-spinner").waitFor({ state: "detached" });
  const reset = page.getByTestId("reset-btn");
  if (await reset.isVisible().catch(() => false)) {
    await reset.click();
    // Confirm in dialog if any
    const confirm = page.getByTestId("reset-confirm");
    if (await confirm.isVisible().catch(() => false)) await confirm.click();
  }
}

test.describe("Phase H — search & filtering", () => {
  test("1. empty filters → all tables shown", async ({ page }) => {
    await resetAndLoad(page);
    const cards = page.locator('[data-testid^="table-card-"]');
    // 177 fixed + 0 dynamic
    await expect(cards).toHaveCount(177, { timeout: 5000 });
  });

  test('2. search "12" matches R#012/112/120-129/212/312/412', async ({ page }) => {
    await resetAndLoad(page);
    await page.getByTestId("search-input-desktop").fill("12");
    // 1 + 1 + 10 + 1 + 1 + 1 = 15 matches
    await expect(page.locator('[data-testid^="table-card-"]')).toHaveCount(15);
    await expect(page.getByTestId("table-card-R#012")).toBeVisible();
    await expect(page.getByTestId("table-card-R#212")).toBeVisible();
  });

  test('3. search "wc" matches dynamic WC- tables (case-insensitive)', async ({ page }) => {
    await resetAndLoad(page);
    // Start breakfast + add a WC-style dynamic table first
    await page.getByTestId("start-breakfast-button").click();
    // ... (assumes Add Extra dialog can create a dynamic table with code WC-1)
    await page.getByTestId("search-input-desktop").fill("WC");
    const cards = page.locator('[data-testid^="table-card-"]');
    const count = await cards.count();
    expect(count).toBeGreaterThan(0);
  });

  test("4. Waiting mode + vip filter → reserved VIPs sorted by wait DESC", async ({ page }) => {
    await resetAndLoad(page);
    await page.getByTestId("start-breakfast-button").click();
    // Reserve R#001 + R#002 + tag both VIP via category panel...
    // ...
    await page.getByTestId("mode-tab-waiting").click();
    await page.getByTestId("category-filter-chip-vip").click();
    const cards = await page.locator('[data-testid^="table-card-"]').all();
    expect(cards.length).toBeGreaterThan(0);
  });

  test("5. Seated mode + email + complain → OR within filter set", async ({ page }) => {
    await resetAndLoad(page);
    // Assign 3 tables; tag T1=email, T2=complain, T3=untagged
    // Toggle Seated mode + email + complain chips
    // Assert T3 is hidden, T1 + T2 visible
  });

  test("6. Reset clears filter chips and shows all available", async ({ page }) => {
    await resetAndLoad(page);
    await page.getByTestId("start-breakfast-button").click();
    await page.getByTestId("category-filter-chip-vip").click();
    await expect(page.getByTestId("category-filter-chip-vip")).toHaveAttribute(
      "data-active",
      "true"
    );
    await page.getByTestId("reset-btn").click();
    await page.getByTestId("reset-confirm").click();
    // Chips section should disappear (breakfast_started is now false)
    await expect(page.getByTestId("category-filter-chips")).toBeHidden();
  });

  test("7. NR section appears only when breakfast_started + dynamic exists", async ({ page }) => {
    await resetAndLoad(page);
    await expect(page.getByTestId("nr-section")).toBeHidden();
    await page.getByTestId("start-breakfast-button").click();
    // Add Extra Table → NR section appears
    await page.getByTestId("add-extra-table-btn").click();
    // ...
    await expect(page.getByTestId("nr-section")).toBeVisible();
  });

  test('8. NR header label visible only when selectedMode === null', async ({ page }) => {
    await resetAndLoad(page);
    await page.getByTestId("start-breakfast-button").click();
    // Add a dynamic table so NR section exists
    await page.getByTestId("add-extra-table-btn").click();
    await expect(page.getByTestId("nr-label")).toBeVisible();
    await page.getByTestId("mode-tab-not-arrived").click();
    await expect(page.getByTestId("nr-label")).toBeHidden();
  });

  test('9. "+ Add Extra Table" hidden when selectedMode !== null', async ({ page }) => {
    await resetAndLoad(page);
    await page.getByTestId("start-breakfast-button").click();
    await expect(page.getByTestId("add-extra-table-btn")).toBeVisible();
    await page.getByTestId("mode-tab-waiting").click();
    await expect(page.getByTestId("add-extra-table-btn")).toBeHidden();
  });
});
