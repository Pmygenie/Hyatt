/**
 * Phase G E2E — Two-tab / two-browser-context sync.
 *
 * Doc 16 §8 scenario #3: Open two tabs sharing the same backend, assign
 * a table in tab A, verify tab B reflects the new status within ~12s
 * (10s poll interval + 2s grace).
 *
 * Validates Δ-11 #1 (10s polling) + Δ-11 #5 (staleTime: 0 reconcile)
 * + C-18 (polling pause is reversible — after tab A's mutation
 * settles, both tabs resume polling).
 */
import { test, expect } from "@playwright/test";

const BASE_URL = process.env.E2E_BASE_URL || "http://localhost:3000";
const POLL_GRACE_MS = 12_000;

test.describe("Phase G — two-tab sync", () => {
  test("tab B reflects tab A's assign within 12s", async ({ browser }) => {
    const ctxA = await browser.newContext();
    const ctxB = await browser.newContext();
    const pageA = await ctxA.newPage();
    const pageB = await ctxB.newPage();

    await Promise.all([pageA.goto(BASE_URL), pageB.goto(BASE_URL)]);
    await Promise.all([
      pageA.getByTestId("loading-spinner").waitFor({ state: "detached" }),
      pageB.getByTestId("loading-spinner").waitFor({ state: "detached" }),
    ]);

    const startBtn = pageA.getByTestId("start-breakfast-button");
    if (await startBtn.isVisible().catch(() => false)) {
      await startBtn.click();
    }

    // Tab A — assign R#005 directly.
    await pageA.getByTestId(/^(available-card|table-card)-R#005$/).first().click();
    await pageA.getByTestId("assign-button").click();
    await pageA.getByTestId("dialog-adult-input").fill("2");
    await pageA.getByTestId("dialog-submit-button").click();
    await pageA.getByTestId("occupied-card-R#005").waitFor({ state: "visible" });

    // Tab B — should pick up the occupied state within the poll window.
    await expect(pageB.getByTestId("occupied-card-R#005")).toBeVisible({
      timeout: POLL_GRACE_MS,
    });

    await ctxA.close();
    await ctxB.close();
  });
});
