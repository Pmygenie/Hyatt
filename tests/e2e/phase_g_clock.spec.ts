/**
 * Phase G E2E — Clock advance test.
 *
 * Doc 16 §8 scenario #1: Reserve a table, freeze the clock with
 * `page.clock.install()`, advance 60s, verify the card shows the
 * waiting string "1 Min 0s" (same as Flutter).
 *
 * Pre-conditions:
 *  - Backend reset to a clean seed (177 tables, none reserved).
 *  - Breakfast started.
 *  - REACT_APP_BACKEND_URL points at a reachable backend.
 *
 * Run: `npx playwright test tests/e2e/phase_g_clock.spec.ts`
 */
import { test, expect } from "@playwright/test";

const BASE_URL = process.env.E2E_BASE_URL || "http://localhost:3000";

test.describe("Phase G — clock advance", () => {
  test("waiting string ticks up to '1 Min 0s' after 60 seconds", async ({ page }) => {
    // Install fake clock BEFORE navigation so `Date.now()` is controlled
    // throughout the page lifecycle.
    await page.clock.install({ time: new Date("2026-01-01T08:00:00Z") });

    await page.goto(BASE_URL);
    // Wait for grid to hydrate.
    await page.getByTestId("loading-spinner").waitFor({ state: "detached" });

    // Reset + Start Breakfast to ensure a known state.
    // (Either the Reset button or Start Breakfast button is visible; click whichever.)
    const startBtn = page.getByTestId("start-breakfast-button");
    if (await startBtn.isVisible().catch(() => false)) {
      await startBtn.click();
    }

    // Reserve R#001 via post-breakfast dialog.
    await page.getByTestId(/^(available-card|table-card)-R#001$/).first().click();
    await page.getByTestId("reserve-button").click();
    await page.getByTestId("dialog-adult-input").fill("2");
    await page.getByTestId("dialog-children-input").fill("0");
    await page.getByTestId("dialog-submit-button").click();

    // The waiting time starts at ~0s. Advance the fake clock.
    await page.clock.pauseAt(new Date("2026-01-01T08:01:00Z"));

    // Sanity check: must NOT show the TZ-offset signature (CR-0013).
    // A regression of the naïve-datetime bug would render `>= 330 Min` for
    // an IST viewer; assert the bug is dead before checking the positive.
    const waitingNode = page.getByTestId("waiting-time-R#001");
    await expect(waitingNode).not.toHaveText(/^\d{3,} Min/, { timeout: 3000 });

    // The setInterval(1000) should have ticked the store, recomputing the
    // waiting string. Assert the card now displays "1 Min 0s".
    await expect(waitingNode).toHaveText("1 Min 0s", { timeout: 5000 });
  });
});
