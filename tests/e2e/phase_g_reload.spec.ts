/**
 * Phase G E2E — Page reload persistence.
 *
 * Doc 16 §8 scenario #2: Reserve a table, reload the page, verify the
 * waiting/elapsed timer continues from the persisted server-side
 * timestamp (no reset to 0).
 *
 * This validates CONSTRAINT C-15: server is the start-time authority,
 * not the client.
 */
import { test, expect } from "@playwright/test";

const BASE_URL = process.env.E2E_BASE_URL || "http://localhost:3000";

test.describe("Phase G — reload persistence", () => {
  test("waiting timer continues across page reload", async ({ page }) => {
    await page.goto(BASE_URL);
    await page.getByTestId("loading-spinner").waitFor({ state: "detached" });

    const startBtn = page.getByTestId("start-breakfast-button");
    if (await startBtn.isVisible().catch(() => false)) {
      await startBtn.click();
    }

    // Reserve R#002.
    await page.getByTestId(/^(available-card|table-card)-R#002$/).first().click();
    await page.getByTestId("reserve-button").click();
    await page.getByTestId("dialog-adult-input").fill("3");
    await page.getByTestId("dialog-submit-button").click();

    // Wait for the card to flip to reserved.
    await page.getByTestId("reserved-card-R#002").waitFor({ state: "visible" });

    // Let real time accrue ~3s so a reload would visibly reset if the
    // client were the authority.
    await page.waitForTimeout(3000);
    const before = await page.getByTestId("waiting-time-R#002").textContent();

    // Reload.
    await page.reload();
    await page.getByTestId("loading-spinner").waitFor({ state: "detached" });

    // The waiting string should be >= the value captured pre-reload,
    // proving the timer kept counting from the server timestamp.
    const after = await page.getByTestId("waiting-time-R#002").textContent();
    expect(after).toBeTruthy();
    // Convert "Ns" / "M Min Ns" strings into seconds for monotonic check.
    const toSeconds = (s: string | null) => {
      if (!s) return 0;
      const m = s.match(/(?:(\d+)\s*Min\s*)?(\d+)s/);
      if (!m) return 0;
      return (parseInt(m[1] || "0") * 60) + parseInt(m[2] || "0");
    };
    expect(toSeconds(after!)).toBeGreaterThanOrEqual(toSeconds(before!));
  });
});
