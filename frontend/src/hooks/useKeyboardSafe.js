/**
 * useKeyboardSafe — CR-0030.
 *
 * Returns dynamic `top` and `maxHeight` CSS values based on
 * window.visualViewport. When the mobile keyboard opens, the
 * visual viewport shrinks — this hook repositions dialogs to
 * stay centered in the visible area above the keyboard.
 *
 * Threshold filter: only repositions when viewport height changes
 * by >100px (keyboard open/close). Ignores minor fluctuations
 * from field-to-field focus switches to prevent jitter.
 *
 * Desktop (no keyboard): returns defaults (centered at 50%).
 */
import { useState, useEffect, useCallback, useRef } from "react";

const THRESHOLD = 100;

export default function useKeyboardSafe() {
  const [style, setStyle] = useState({ top: "50%", maxHeight: "96vh" });
  const baseHeight = useRef(null);
  const keyboardOpen = useRef(false);

  const update = useCallback(() => {
    const vv = window.visualViewport;
    if (!vv) return;

    // Capture the full viewport height on first run (keyboard closed)
    if (baseHeight.current === null) {
      baseHeight.current = vv.height;
    }

    const delta = baseHeight.current - vv.height;

    if (!keyboardOpen.current && delta > THRESHOLD) {
      // Keyboard just opened
      keyboardOpen.current = true;
    } else if (keyboardOpen.current && delta < THRESHOLD) {
      // Keyboard just closed
      keyboardOpen.current = false;
      baseHeight.current = vv.height;
    }

    if (keyboardOpen.current) {
      // Keyboard is open — center dialog in visible area
      const top = vv.offsetTop + vv.height / 2;
      const maxH = vv.height * 0.94;
      setStyle({ top: `${top}px`, maxHeight: `${maxH}px` });
    } else {
      // Keyboard closed — default centered
      setStyle({ top: "50%", maxHeight: "96vh" });
    }
  }, []);

  useEffect(() => {
    const vv = window.visualViewport;
    if (!vv) return;

    update();

    vv.addEventListener("resize", update);
    vv.addEventListener("scroll", update);

    return () => {
      vv.removeEventListener("resize", update);
      vv.removeEventListener("scroll", update);
    };
  }, [update]);

  return style;
}
