import { useEffect } from "react";
import useAppStore from "@/store/useAppStore";

/**
 * Phase G (Δ-11) — global 1s tick driver.
 *
 * One `setInterval(1000)` per app lifetime. Bumps `useAppStore.tick`
 * so timer-bearing cards re-derive their elapsed/waiting strings.
 *
 * Behaviour locks (see CONSTRAINTS C-16, C-17):
 *  - Runs only while `document.visibilityState === 'visible'`.
 *  - On `visibilitychange` → `visible`, force-bumps once immediately
 *    (covers browser-tab throttling — R-G-01 in phase_g_discovery.md).
 *  - Cleans up on unmount (clears interval + removes listener).
 *  - No catch-up loop; missed ticks are acceptable because formatters
 *    read absolute timestamps anyway.
 *
 * Mount once at the top of `<HomePage>`. Calling it from multiple
 * places would multiply the tick rate — don't.
 */
export default function useTimerTick() {
  const bumpTick = useAppStore((s) => s.bumpTick);

  useEffect(() => {
    let intervalId = null;

    const start = () => {
      if (intervalId !== null) return;
      intervalId = setInterval(() => {
        bumpTick();
      }, 1000);
    };

    const stop = () => {
      if (intervalId !== null) {
        clearInterval(intervalId);
        intervalId = null;
      }
    };

    const handleVisibility = () => {
      if (document.visibilityState === "visible") {
        // Force-bump so the UI immediately reflects time elapsed while
        // the tab was hidden, then resume the interval.
        bumpTick();
        start();
      } else {
        stop();
      }
    };

    if (document.visibilityState === "visible") {
      start();
    }
    document.addEventListener("visibilitychange", handleVisibility);

    return () => {
      stop();
      document.removeEventListener("visibilitychange", handleVisibility);
    };
  }, [bumpTick]);
}
